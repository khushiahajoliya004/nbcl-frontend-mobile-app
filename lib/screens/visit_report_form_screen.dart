import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../models/visit_form_model.dart';
import '../models/distributor_model.dart';
import '../models/sales_visit_model.dart';
import '../providers/visit_form_provider.dart';
import '../providers/sales_planning_provider.dart';
import '../theme/app_theme.dart';
import 'create_order_screen.dart';

class VisitReportFormScreen extends StatefulWidget {
  final SalesVisit visit;
  final Distributor distributor;
  final double? latitude;
  final double? longitude;

  const VisitReportFormScreen({
    Key? key,
    required this.visit,
    required this.distributor,
    this.latitude,
    this.longitude,
  }) : super(key: key);

  @override
  State<VisitReportFormScreen> createState() => _VisitReportFormScreenState();
}

class _VisitReportFormScreenState extends State<VisitReportFormScreen> {
  VisitFormTemplate? _template;
  bool _isLoading = true;
  final Map<String, FormAnswer> _answers = {};
  final Map<String, TextEditingController> _textControllers = {};

  @override
  void initState() {
    super.initState();
    _loadTemplate();
  }

  @override
  void dispose() {
    for (var controller in _textControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _loadTemplate() async {
    final provider = context.read<VisitFormProvider>();
    await provider.loadDefaultTemplate();
    
    setState(() {
      _template = provider.defaultTemplate;
      _isLoading = false;
      _initializeAnswers();
    });
  }

  void _initializeAnswers() {
    if (_template == null) return;
    for (var question in _template!.questions) {
      _answers[question.id] = FormAnswer(questionId: question.id);
      if (_needsTextController(question.questionType)) {
        _textControllers[question.id] = TextEditingController();
      }
    }
  }

  bool _needsTextController(QuestionType type) {
    return type == QuestionType.text ||
        type == QuestionType.textarea ||
        type == QuestionType.number;
  }


  bool _validateForm() {
    if (_template == null) return false;
    for (var question in _template!.questions) {
      if (question.isRequired) {
        final answer = _answers[question.id];
        if (answer == null) return false;
        if (question.questionType == QuestionType.checkbox) {
          if (answer.answerArray == null || answer.answerArray!.isEmpty) {
            _showError('Please answer: ${question.question}');
            return false;
          }
        } else {
          if (answer.answer == null || answer.answer!.isEmpty) {
            _showError('Please answer: ${question.question}');
            return false;
          }
        }
      }
    }
    return true;
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red.shade600,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  Future<void> _submitForm() async {
    if (!_validateForm()) return;
    final formProvider = context.read<VisitFormProvider>();
    final salesProvider = context.read<SalesPlanningProvider>();
    
    final success = await formProvider.submitResponse(
      visitId: widget.visit.id,
      templateId: _template!.id,
      distributorId: widget.distributor.id,
      answers: _answers.values.toList(),
      latitude: widget.latitude,
      longitude: widget.longitude,
    );
    
    if (success && mounted) {
      // Complete the visit
      await salesProvider.completeVisitNoOrder(widget.visit.id);
      
      // Show success dialog with option to create order
      _showSuccessDialog();
    } else if (mounted) {
      _showError('Failed to submit report. Please try again.');
    }
  }

  void _showSuccessDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.green.shade100,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.check, color: Colors.green.shade700, size: 24),
            ),
            const SizedBox(width: 12),
            const Text('Visit Completed'),
          ],
        ),
        content: const Text(
          'Visit report submitted and visit marked as completed. Would you like to create an order for this distributor?',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context); // Close dialog
              Navigator.pop(context, true); // Return to previous screen
            },
            child: const Text('No, Done'),
          ),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.pop(context); // Close dialog
              _navigateToCreateOrder();
            },
            icon: const Icon(Icons.shopping_cart_rounded, size: 18),
            label: const Text('Create Order'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  void _navigateToCreateOrder() async {
    if (widget.distributor.category == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Distributor has no category assigned'),
          backgroundColor: Colors.red.shade600,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          margin: const EdgeInsets.all(16),
        ),
      );
      Navigator.pop(context, true);
      return;
    }

    final result = await Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => CreateOrderScreen(
          distributor: widget.distributor,
          visitId: widget.visit.id,
        ),
      ),
    );
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        backgroundColor: AppTheme.primaryColor,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Visit Report',
          style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w600),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _template == null
              ? _buildNoTemplate()
              : _buildForm(),
    );
  }

  Widget _buildNoTemplate() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.assignment_outlined, size: 64, color: Colors.grey.shade400),
            const SizedBox(height: 16),
            const Text('No Visit Report Form', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Text('No default visit report form has been configured.',
                textAlign: TextAlign.center, style: TextStyle(color: Colors.grey.shade600)),
          ],
        ),
      ),
    );
  }


  Widget _buildForm() {
    return Column(
      children: [
        _buildDistributorHeader(),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_template!.name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                if (_template!.description != null) ...[
                  const SizedBox(height: 4),
                  Text(_template!.description!, style: TextStyle(color: Colors.grey.shade600, fontSize: 14)),
                ],
                const SizedBox(height: 20),
                ..._template!.questions.map((q) => _buildQuestion(q)),
                const SizedBox(height: 80),
              ],
            ),
          ),
        ),
        _buildSubmitButton(),
      ],
    );
  }

  Widget _buildDistributorHeader() {
    return Container(
      padding: const EdgeInsets.all(16),
      color: Colors.white,
      child: Row(
        children: [
          Container(
            width: 48, height: 48,
            decoration: BoxDecoration(
              color: AppTheme.primaryColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Text(
                widget.distributor.name.isNotEmpty ? widget.distributor.name[0].toUpperCase() : 'D',
                style: TextStyle(color: AppTheme.primaryColor, fontSize: 20, fontWeight: FontWeight.bold),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.distributor.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                Text(widget.distributor.code, style: TextStyle(fontSize: 13, color: Colors.grey.shade600)),
              ],
            ),
          ),
        ],
      ),
    );
  }


  Widget _buildQuestion(VisitFormQuestion question) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  question.question,
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                ),
              ),
              if (question.isRequired)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(color: Colors.red.shade50, borderRadius: BorderRadius.circular(8)),
                  child: Text('Required', style: TextStyle(fontSize: 11, color: Colors.red.shade700)),
                ),
            ],
          ),
          if (question.helpText != null) ...[
            const SizedBox(height: 4),
            Text(question.helpText!, style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
          ],
          const SizedBox(height: 12),
          _buildQuestionInput(question),
        ],
      ),
    );
  }

  Widget _buildQuestionInput(VisitFormQuestion question) {
    switch (question.questionType) {
      case QuestionType.text:
        return _buildTextField(question);
      case QuestionType.textarea:
        return _buildTextArea(question);
      case QuestionType.number:
        return _buildNumberField(question);
      case QuestionType.radio:
        return _buildRadioGroup(question);
      case QuestionType.checkbox:
        return _buildCheckboxGroup(question);
      case QuestionType.dropdown:
        return _buildDropdown(question);
      case QuestionType.date:
        return _buildDatePicker(question);
      case QuestionType.rating:
        return _buildRating(question);
    }
  }


  Widget _buildTextField(VisitFormQuestion question) {
    return TextField(
      controller: _textControllers[question.id],
      decoration: InputDecoration(
        hintText: question.placeholder ?? 'Enter your answer',
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
      onChanged: (value) => _answers[question.id]?.answer = value,
    );
  }

  Widget _buildTextArea(VisitFormQuestion question) {
    return TextField(
      controller: _textControllers[question.id],
      maxLines: 4,
      decoration: InputDecoration(
        hintText: question.placeholder ?? 'Enter your answer',
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        contentPadding: const EdgeInsets.all(14),
      ),
      onChanged: (value) => _answers[question.id]?.answer = value,
    );
  }

  Widget _buildNumberField(VisitFormQuestion question) {
    return TextField(
      controller: _textControllers[question.id],
      keyboardType: TextInputType.number,
      decoration: InputDecoration(
        hintText: question.placeholder ?? 'Enter number',
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
      onChanged: (value) => _answers[question.id]?.answer = value,
    );
  }

  Widget _buildRadioGroup(VisitFormQuestion question) {
    return Column(
      children: question.options.map((option) {
        final isSelected = _answers[question.id]?.answer == option;
        return InkWell(
          onTap: () => setState(() => _answers[question.id]?.answer = option),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
            margin: const EdgeInsets.only(bottom: 8),
            decoration: BoxDecoration(
              border: Border.all(color: isSelected ? AppTheme.primaryColor : Colors.grey.shade300),
              borderRadius: BorderRadius.circular(10),
              color: isSelected ? AppTheme.primaryColor.withOpacity(0.05) : null,
            ),
            child: Row(
              children: [
                Icon(isSelected ? Icons.radio_button_checked : Icons.radio_button_off,
                    color: isSelected ? AppTheme.primaryColor : Colors.grey.shade400, size: 22),
                const SizedBox(width: 12),
                Text(option, style: TextStyle(fontSize: 14, color: isSelected ? AppTheme.primaryColor : null)),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }


  Widget _buildCheckboxGroup(VisitFormQuestion question) {
    final selected = _answers[question.id]?.answerArray ?? [];
    return Column(
      children: question.options.map((option) {
        final isSelected = selected.contains(option);
        return InkWell(
          onTap: () {
            setState(() {
              if (isSelected) {
                selected.remove(option);
              } else {
                selected.add(option);
              }
              _answers[question.id]?.answerArray = selected;
            });
          },
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
            margin: const EdgeInsets.only(bottom: 8),
            decoration: BoxDecoration(
              border: Border.all(color: isSelected ? AppTheme.primaryColor : Colors.grey.shade300),
              borderRadius: BorderRadius.circular(10),
              color: isSelected ? AppTheme.primaryColor.withOpacity(0.05) : null,
            ),
            child: Row(
              children: [
                Icon(isSelected ? Icons.check_box : Icons.check_box_outline_blank,
                    color: isSelected ? AppTheme.primaryColor : Colors.grey.shade400, size: 22),
                const SizedBox(width: 12),
                Text(option, style: TextStyle(fontSize: 14, color: isSelected ? AppTheme.primaryColor : null)),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildDropdown(VisitFormQuestion question) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(10),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          isExpanded: true,
          hint: Text(question.placeholder ?? 'Select an option'),
          value: _answers[question.id]?.answer?.isNotEmpty == true ? _answers[question.id]?.answer : null,
          items: question.options.map((opt) => DropdownMenuItem(value: opt, child: Text(opt))).toList(),
          onChanged: (value) => setState(() => _answers[question.id]?.answer = value),
        ),
      ),
    );
  }


  Widget _buildDatePicker(VisitFormQuestion question) {
    final dateStr = _answers[question.id]?.answer;
    return InkWell(
      onTap: () async {
        final date = await showDatePicker(
          context: context,
          initialDate: DateTime.now(),
          firstDate: DateTime(2020),
          lastDate: DateTime(2030),
        );
        if (date != null) {
          setState(() => _answers[question.id]?.answer = DateFormat('yyyy-MM-dd').format(date));
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey.shade300),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            Icon(Icons.calendar_today, color: Colors.grey.shade600, size: 20),
            const SizedBox(width: 12),
            Text(
              dateStr ?? 'Select date',
              style: TextStyle(color: dateStr != null ? Colors.black : Colors.grey.shade500),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRating(VisitFormQuestion question) {
    final rating = int.tryParse(_answers[question.id]?.answer ?? '0') ?? 0;
    return Row(
      children: List.generate(5, (index) {
        final starNum = index + 1;
        return GestureDetector(
          onTap: () => setState(() => _answers[question.id]?.answer = starNum.toString()),
          child: Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Icon(
              starNum <= rating ? Icons.star : Icons.star_border,
              color: starNum <= rating ? Colors.amber : Colors.grey.shade400,
              size: 36,
            ),
          ),
        );
      }),
    );
  }

  Widget _buildSubmitButton() {
    return Consumer<VisitFormProvider>(
      builder: (context, provider, _) {
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 10, offset: const Offset(0, -2))],
          ),
          child: SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: provider.isSubmitting ? null : _submitForm,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: provider.isSubmitting
                  ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Text('Submit Report', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            ),
          ),
        );
      },
    );
  }
}
