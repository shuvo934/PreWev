import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:prewev/models/family_member.dart';
import 'package:prewev/repositories/family_member_repository.dart';
import 'package:prewev/utilities/avatar_color_picker.dart';

/// The family as the whole app sees it: all members, and which member's
/// health information is being shown right now (the "selected" member).
///
/// Works like AppSettings: a ChangeNotifier, so every screen that reads it
/// through FamilyScope rebuilds by itself when something changes.
///
/// Rules it keeps:
/// - The selected member is remembered after the app is closed.
/// - If nobody is selected (or the selected member was deleted),
///   the primary account is shown.
class FamilyStore extends ChangeNotifier {
  /// The one store used by the app. It is created in main.dart once the
  /// database is open. Tests create their own with a test database.
  static FamilyStore? instance;

  /// Name used to remember the selected member on the phone.
  static const String _selectedKey = 'selected_member_id';

  final FamilyMemberRepository _repository;

  FamilyStore(this._repository);

  List<FamilyMember> _members = [];
  String? _selectedId;

  /// Photos already read from the database, so lists do not read them again.
  /// A key with a null value means "this member has no photo".
  final Map<String, Uint8List?> _photoCache = {};

  /// ================= READING =================

  /// All members: the primary account first.
  List<FamilyMember> get members => List.unmodifiable(_members);

  FamilyMember? get primary {
    for (final member in _members) {
      if (member.isPrimary) return member;
    }
    return null;
  }

  /// false on the very first start, before the user creates their profile.
  bool get hasPrimary => primary != null;

  /// The member whose information the screens show now.
  FamilyMember? get selected {
    for (final member in _members) {
      if (member.id == _selectedId) return member;
    }
    return primary;
  }

  /// true when someone other than the primary account is selected
  /// (the Today screen then shows the blue "… -এর তথ্য দেখছেন" notice).
  bool get isViewingOtherMember {
    final current = selected;
    return current != null && !current.isPrimary;
  }

  /// ================= LOAD =================
  /// Reads members from the database and the remembered selection.
  Future<void> load() async {
    _members = await _repository.getAll();
    try {
      final prefs = await SharedPreferences.getInstance();
      _selectedId = prefs.getString(_selectedKey);
    } catch (_) {
      _selectedId = null; // fall back to the primary account
    }
    notifyListeners();
  }

  /// A colour for someone new: one that nobody in the family uses yet.
  int pickNewAvatarColor() => AvatarColorPicker.pickUnused(_members.map((m) => m.avatarColor));

  /// ================= CHANGE =================

  Future<FamilyMember> addMember({
    required String fullName,
    String? phone,
    required Gender gender,
    required DateTime dateOfBirth,
    required String relationship,
    bool isPrimary = false,
    Uint8List? photo,
    int? avatarColor,
  }) async {
    final member = await _repository.add(
      fullName: fullName,
      phone: phone,
      gender: gender,
      dateOfBirth: dateOfBirth,
      relationship: relationship,
      isPrimary: isPrimary,
      avatarColor: avatarColor,
    );
    if (photo != null) {
      await _repository.savePhoto(member.id, photo);
    }
    _photoCache[member.id] = photo;
    _members = await _repository.getAll();
    notifyListeners();
    return member;
  }

  Future<FamilyMember> updateMember(FamilyMember member) async {
    final saved = await _repository.update(member);
    _members = await _repository.getAll();
    notifyListeners();
    return saved;
  }

  /// Removes a member (never the primary account). If that member was
  /// selected, the app goes back to showing the primary account.
  Future<void> deleteMember(String id) async {
    await _repository.delete(id);
    _photoCache.remove(id);
    _members = await _repository.getAll();
    if (_selectedId == id) {
      await selectMember(primary?.id);
      return; // selectMember already notified
    }
    notifyListeners();
  }

  /// Chooses whose information the screens show. null = primary account.
  Future<void> selectMember(String? id) async {
    _selectedId = id;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      if (id == null) {
        await prefs.remove(_selectedKey);
      } else {
        await prefs.setString(_selectedKey, id);
      }
    } catch (_) {
      // Not remembered next time, but the app keeps working.
    }
  }

  /// ================= PHOTOS =================

  /// The member's photo (null = no photo). Read from the database once.
  Future<Uint8List?> photoOf(String memberId) async {
    if (_photoCache.containsKey(memberId)) return _photoCache[memberId];
    final photo = await _repository.getPhoto(memberId);
    _photoCache[memberId] = photo;
    return photo;
  }

  Future<void> setPhoto(String memberId, Uint8List photo) async {
    await _repository.savePhoto(memberId, photo);
    _photoCache[memberId] = photo;
    notifyListeners();
  }

  Future<void> removePhoto(String memberId) async {
    await _repository.removePhoto(memberId);
    _photoCache[memberId] = null;
    notifyListeners();
  }
}

/// Makes the FamilyStore available to every screen below it.
/// Widgets that call FamilyScope.of(context) rebuild when the family changes.
class FamilyScope extends InheritedNotifier<FamilyStore> {
  const FamilyScope({super.key, required FamilyStore store, required super.child})
      : super(notifier: store);

  static FamilyStore of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<FamilyScope>();
    assert(scope != null, 'FamilyScope is missing above this widget (see main.dart)');
    return scope!.notifier!;
  }
}
