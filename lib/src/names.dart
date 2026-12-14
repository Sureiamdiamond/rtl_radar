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
    _ => null,
  };
  return known ?? widget.runtimeType.toString();
}

/// Flutter widgets that build children with already-resolved (physical)
/// insets or alignments. Without creation tracking (release builds) their
/// internals cannot be told apart from user code, so geometry rules skip
/// everything they build.
bool isFrameworkComposite(Widget widget) => switch (widget) {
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

/// Widgets whose own fields are checked, so the widgets they build from
/// those same fields would only repeat the report.
bool reportsOwnGeometry(Widget widget) =>
    widget is Container || widget is AnimatedContainer || widget is Card;
