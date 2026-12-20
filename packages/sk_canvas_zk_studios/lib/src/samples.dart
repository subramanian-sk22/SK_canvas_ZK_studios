import 'project.dart';

/// Built-in sample screens. Every request creates fresh, editable layers.
enum SKScreenSample {
  login('Sign in', '#f5f4ff'),
  dashboard('Dashboard', '#f4f7fb'),
  shop('Product', '#fff8ee'),
  profile('Profile', '#f4fbf9'),
  study('Study room', '#ffffff');

  final String title;
  final String background;
  const SKScreenSample(this.title, this.background);

  SKCanvasProject create() {
    final p = SKCanvasProject.blank(name: title, width: 390, height: 844);
    p.data['background'] = background;
    const ink = '#172033';
    const muted = '#526176';
    void add(
      String type,
      String text,
      int x,
      int y,
      int w,
      int h, {
      int font = 16,
      String fill = '#ffffff',
      String color = ink,
      String? look,
      String? shape,
      String? align,
      String? icon,
      int radius = 16,
    }) {
      final b = skLayer(type, text: text, x: x, y: y)
        ..addAll({
          'w': w,
          'h': h,
          'font': font,
          'fill': fill,
          'ink': color,
          'radius': radius
        });
      if (look != null) b['look'] = look;
      if (shape != null) b['shape'] = shape;
      if (align != null) b['align'] = align;
      if (icon != null) {
        b['icon'] = icon;
        b['only'] = text.isEmpty;
      }
      if (type == 'Button')
        b['message'] = text.isEmpty ? 'Action selected' : '$text selected';
      p.layers.add(b);
    }

    void heading(String text, int y) =>
        add('Heading', text, 24, y, 342, 54, font: 30);
    void caption(String text, int y) =>
        add('Text', text, 24, y, 342, 48, color: muted);
    void primary(String text, int y, {String fill = '#5542ce'}) =>
        add('Button', text, 24, y, 342, 56, fill: fill, color: '#ffffff');
    void card(String text, int y, {String fill = '#ffffff'}) =>
        add('Card', text, 24, y, 342, 90, fill: fill, font: 18);

    switch (this) {
      case SKScreenSample.login:
        add('Shape', '', 159, 56, 72, 72,
            fill: '#5542ce', color: '#ffffff', icon: 'Favorite');
        heading('Welcome back', 156);
        caption('Sign in to continue to your workspace.', 212);
        add('Text', 'Email address', 24, 292, 342, 28);
        add('Field', 'name@example.com', 24, 326, 342, 56, color: muted);
        add('Text', 'Password', 24, 402, 342, 28);
        add('Field', 'Enter password', 24, 436, 342, 56, color: muted);
        primary('Sign in', 530);
        add('Button', 'Create account', 24, 602, 342, 52,
            look: 'Outline', fill: '#5542ce', color: '#5542ce');
        break;
      case SKScreenSample.dashboard:
        heading('Overview', 38);
        caption('Your weekly activity', 94);
        add('Card', '', 24, 160, 342, 150, fill: '#263652');
        add('Text', 'Total projects', 44, 176, 300, 36, color: '#c9d6ed');
        add('Heading', '24', 44, 218, 300, 60, color: '#ffffff', font: 42);
        add('Card', '12   Completed', 24, 334, 165, 106,
            fill: '#dcece4', font: 17);
        add('Card', '8   In progress', 201, 334, 165, 106,
            fill: '#e8e5ff', font: 17);
        add('Heading', 'Recent projects', 24, 470, 342, 44, font: 23);
        card('Website redesign', 530);
        card('Mobile app / Draft', 634);
        primary('New project', 750, fill: '#263652');
        break;
      case SKScreenSample.shop:
        heading('Discover', 34);
        caption('Everyday essentials', 88);
        add('Shape', '', 24, 150, 342, 260, shape: 'Rounded', fill: '#dbc5ab');
        add('Shape', '', 131, 204, 128, 128,
            fill: '#fff8ee', color: '#9d6c42', icon: 'Star', font: 58);
        add('Heading', 'Studio collection', 24, 438, 342, 48, font: 26);
        caption('A simple everyday favorite.', 484);
        add('Heading', '₹ 1,499', 24, 550, 342, 48);
        primary('Add to cart', 638, fill: '#805537');
        add('Button', 'Save for later', 24, 708, 342, 56,
            look: 'Outline', fill: '#805537', color: '#805537');
        break;
      case SKScreenSample.profile:
        heading('My account', 32);
        add('Shape', '', 151, 110, 88, 88,
            fill: '#15765e', color: '#ffffff', icon: 'Favorite', font: 34);
        add('Heading', 'Alex Morgan', 24, 214, 342, 42,
            align: 'center', font: 26);
        add('Text', 'Personal workspace', 24, 256, 342, 38,
            align: 'center', color: muted);
        card('Account details', 330);
        card('Notifications', 434);
        card('Privacy settings', 538);
        primary('Edit profile', 678, fill: '#15765e');
        break;
      case SKScreenSample.study:
        add('Shape', '', 24, 42, 52, 52,
            fill: '#5542ce', color: '#ffffff', icon: 'Star');
        add('Text', 'STUDY ROOM', 90, 42, 226, 52);
        heading('Ready to focus?', 128);
        caption('Choose one goal for the next 25 minutes.', 194);
        add('Card', '', 24, 270, 342, 148, fill: '#eeebff');
        add('Heading', 'Today’s challenge', 42, 294, 306, 42, font: 22);
        add('Text', 'Solve three probability questions.', 42, 340, 306, 54);
        add('Field', 'My goal', 24, 460, 342, 58, color: muted);
        add('Button', 'Start session', 24, 546, 210, 56,
            fill: '#5542ce', color: '#ffffff', icon: 'Play');
        add('Button', 'Later', 248, 546, 118, 56,
            look: 'Outline', fill: '#5542ce', color: '#5542ce');
        break;
    }
    return p.copy();
  }
}
