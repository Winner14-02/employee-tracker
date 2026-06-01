class SalaryModel {
  final int     id;
  final int     employeeId;
  final String? employeeName;
  final String  month;
  final double  baseSalary;
  final double  allowances;
  final double  deductions;
  final String  status; // 'pending' | 'paid'

  SalaryModel({
    required this.id,
    required this.employeeId,
    this.employeeName,
    required this.month,
    required this.baseSalary,
    required this.allowances,
    required this.deductions,
    required this.status,
  });

  double get netPay    => baseSalary + allowances - deductions;
  double get netSalary => netPay; // alias for compatibility

  factory SalaryModel.fromJson(Map<String, dynamic> json) => SalaryModel(
    id:           (json['id'] as num).toInt(),
    employeeId:   (json['employee_id'] as num).toInt(),
    employeeName: json['employee']?['name'] as String?,
    month:        json['month'] as String,
    baseSalary:   double.parse(json['base_salary'].toString()),
    allowances:   double.parse(json['allowances'].toString()),
    deductions:   double.parse(json['deductions'].toString()),
    status:       json['status'] as String? ?? 'pending',
  );
}