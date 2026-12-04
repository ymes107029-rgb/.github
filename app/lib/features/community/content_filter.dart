import '../learning/models.dart' show normalizeAnswer;

/// Why a piece of user text cannot be posted.
enum ContentIssue { empty, tooLong, personalInfo, link, inappropriate }

/// First line of defence for posts, replies and chat (plan 2.6, 17.7–17.8).
///
/// It runs on the device so learners get instant feedback. It is not
/// enough alone: the server must repeat these checks and moderators
/// review reports. The word list is a small starter set to extend.
ContentIssue? checkContent(String text, {int maxLength = 2000}) {
  final t = text.trim();
  if (t.isEmpty) return ContentIssue.empty;
  if (t.runes.length > maxLength) return ContentIssue.tooLong;
  final flat = normalizeAnswer(t); // half-width, lower case, no spaces
  if (_email.hasMatch(flat) ||
      _longNumber.hasMatch(flat) ||
      _contactHints.any(flat.contains)) {
    return ContentIssue.personalInfo;
  }
  if (_links.hasMatch(flat)) return ContentIssue.link;
  if (_blockedWords.any(flat.contains)) return ContentIssue.inappropriate;
  return null;
}

final _links = RegExp(r'https?://|www\.|\.(com|net|org|tw|io|me)(/|$)');
final _email = RegExp(r'[a-z0-9._%+-]+@[a-z0-9.-]+\.[a-z]{2,}');

/// Phone numbers, ID or card numbers: eight or more digits in a row
/// (spaces were removed; dashes and dots are allowed between digits).
final _longNumber = RegExp(r'\d(?:[-.]?\d){7,}');

/// Ways children are asked to move to private channels.
const _contactHints = [
  'lineid',
  '加我line',
  '加line',
  '我的地址',
  '住在哪',
  '你家在哪',
  '我家地址',
  '電話幾號',
  '电话几号',
  'ig帳號',
  'whatsapp',
  'telegram',
  'snapchat',
];

const _blockedWords = [
  // zh
  '幹你', '干你', '靠北', '白痴', '白癡', '智障', '去死', '廢物', '废物', '賤', '贱',
  '他媽', '他妈', '王八蛋', '婊',
  // en
  'fuck', 'shit', 'bitch', 'bastard', 'asshole', 'retard', 'kys',
  // ja / ko
  '死ね', 'バカ', '시발', '씨발', '병신',
];
