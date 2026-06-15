class GstCalculator {
  // Calculate tax amount on taxable base
  static double getGstAmount(double taxable, double gstRate) {
    return taxable * gstRate / 100;
  }

  // Calculate total price including tax
  static double getTotalWithGst(double taxable, double gstRate) {
    return taxable + getGstAmount(taxable, gstRate);
  }

  // Extract base taxable value from inclusive price
  static double getTaxableFromInclusive(double inclusivePrice, double gstRate) {
    return inclusivePrice / (1 + (gstRate / 100));
  }
}
