/// حساب الزكاة: نصاب ٨٥ جرام دهب، والمستحق ٢٫٥٪ من المال الزكوي.
/// الأرقام كلها على جهاز المستخدم، وسعر الجرام يدخله بنفسه.
class ZakatInput {
  const ZakatInput({
    this.cash = 0,
    this.goldGrams = 0,
    this.goldPricePerGram = 0,
    this.tradeGoods = 0,
    this.owedToMe = 0,
    this.debtsOnMe = 0,
  });
  final double cash;
  final double goldGrams;
  final double goldPricePerGram;
  final double tradeGoods;
  final double owedToMe;
  final double debtsOnMe;

  double get goldValue => goldGrams * goldPricePerGram;
  double get total => cash + goldValue + tradeGoods + owedToMe - debtsOnMe;
  double get nisab => 85 * goldPricePerGram;
  bool get reachedNisab => goldPricePerGram > 0 && total >= nisab;
  double get due => reachedNisab ? total * 0.025 : 0;
}
