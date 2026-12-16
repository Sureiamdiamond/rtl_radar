// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';

/// A readable name for [widget], also in release builds where
/// `runtimeType.toString()` is minified.
String widgetName(Widget widget) {
  final String? known = switch (widget) {
    AnimatedContainer() => 'AnimatedContainer',
    Container() => 'Container',
    AnimatedPadding() => 'AnimatedPadding',
    SliverPadding() => 'SliverPadding',
    Padding() => 'Padding',
    ListView() => 'ListView',
    GridView() => 'GridView',
    SingleChildScrollView() => 'SingleChildScrollView',
    Card() => 'Card',
    ListTile() => 'ListTile',
    Center() => 'Center',
    AnimatedAlign() => 'AnimatedAlign',
    Align() => 'Align',
    Stack() => 'Stack',
    FittedBox() => 'FittedBox',
    DecoratedBox() => 'DecoratedBox',
    ClipRRect() => 'ClipRRect',
    Material() => 'Material',
    AnimatedPositioned() => 'AnimatedPositioned',
    Positioned() => 'Positioned',
    Text() => 'Text',
    RichText() => 'RichText',
    SelectableText() => 'SelectableText',
    TextField() => 'TextField',
    Icon() => 'Icon',
    Row() => 'Row',
    Column() => 'Column',
    Flex() => 'Flex',
    Wrap() => 'Wrap',
    Transform() => 'Transform',
    FractionalTranslation() => 'FractionalTranslation',
    Directionality() => 'Directionality',
    _ => null,
  };
  return known ?? widget.runtimeType.toString();
}

/// Flutter widgets that build children with already-resolved (physical)
/// insets or alignments. Without creation tracking (release builds) their
/// internals cannot be told apart from user code, so geometry rules skip
/// everything they build.
bool isFrameworkComposite(Widget widget) => switch (widget) {
  Container() ||
  AnimatedContainer() ||
  Card() ||
  PositionedDirectional() ||
  AnimatedPositionedDirectional() ||
  ListTile() ||
  AppBar() ||
  SliverAppBar() ||
  SegmentedButton() ||
  ButtonStyleButton() ||
  IconButton() ||
  FloatingActionButton() ||
  TextField() ||
  InputDecorator() ||
  Chip() ||
  RawChip() ||
  Tooltip() ||
  Dialog() ||
  AlertDialog() ||
  SnackBar() ||
  PopupMenuButton() ||
  DropdownButton() ||
  TabBar() ||
  Slider() ||
  Switch() ||
  Checkbox() ||
  Radio() ||
  ExpansionTile() ||
  Stepper() ||
  DataTable() ||
  Drawer() ||
  DrawerController() ||
  NavigationBar() ||
  NavigationRail() ||
  BottomNavigationBar() ||
  SearchBar() ||
  Badge() ||
  RawScrollbar() => true,
  _ => false,
};

/// The widgets a user passes into a composite's slots (`child`, `title`,
/// ...). These are user code even when they sit inside a composite.
List<Widget?> compositeSlots(Widget widget) => switch (widget) {
  ListTile(:final leading, :final title, :final subtitle, :final trailing) =>
    <Widget?>[leading, title, subtitle, trailing],
  AppBar(:final leading, :final title, :final actions, :final bottom) =>
    <Widget?>[leading, title, ...?actions, bottom],
  SliverAppBar(:final leading, :final title, :final actions) => <Widget?>[
    leading,
    title,
    ...?actions,
  ],
  ButtonStyleButton(:final child) => <Widget?>[child],
  IconButton(:final icon) => <Widget?>[icon],
  FloatingActionButton(:final child) => <Widget?>[child],
  Chip(:final avatar, :final label) => <Widget?>[avatar, label],
  RawChip(:final avatar, :final label) => <Widget?>[avatar, label],
  Tooltip(:final child) => <Widget?>[child],
  Dialog(:final child) => <Widget?>[child],
  AlertDialog(:final title, :final content, :final actions) => <Widget?>[
    title,
    content,
    ...?actions,
  ],
  SnackBar(:final content, :final action) => <Widget?>[content, action],
  Drawer(:final child) => <Widget?>[child],
  ExpansionTile(
    :final leading,
    :final title,
    :final subtitle,
    :final trailing,
    :final children,
  ) =>
    <Widget?>[leading, title, subtitle, trailing, ...children],
  Badge(:final label, :final child) => <Widget?>[label, child],
  RawScrollbar(:final child) => <Widget?>[child],
  Container(:final child) => <Widget?>[child],
  AnimatedContainer(:final child) => <Widget?>[child],
  Card(:final child) => <Widget?>[child],
  PositionedDirectional(:final child) => <Widget?>[child],
  AnimatedPositionedDirectional(:final child) => <Widget?>[child],
  _ => const <Widget?>[],
};
