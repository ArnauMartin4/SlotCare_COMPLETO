import 'package:flutter/material.dart';
import '../services/auth_service.dart';

// PANTALLA PRINCIPAL DE AUTH

class AuthScreen extends StatefulWidget {
  final Function(bool, {String rol}) onLoginSuccess;
  const AuthScreen({required this.onLoginSuccess, super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  bool isLogin = true;

  void toggleScreen() {
    setState(() {
      isLogin = !isLogin;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(isLogin ? 'Inici de Sessió' : 'Registre de Pacient'),
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'SlotCare',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).primaryColor,
                ),
              ),
              const SizedBox(height: 40),
              // Aquí decidimos si mostramos Login o Registro
              isLogin
                  ? LoginView(onLoginSuccess: widget.onLoginSuccess)
                  : RegisterView(onRegisterComplete: toggleScreen),

              const SizedBox(height: 20),
              TextButton(
                onPressed: toggleScreen,
                child: Text(
                  isLogin
                      ? 'No tens compte? Registra\'t'
                      : 'Ja tens compte? Inicia Sessió',
                  style: TextStyle(color: Theme.of(context).primaryColor),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

//VISTA DE LOGIN

class LoginView extends StatefulWidget {
  final Function(bool, {String rol}) onLoginSuccess;
  const LoginView({required this.onLoginSuccess, super.key});

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  final _formKey = GlobalKey<FormState>();
  final _userController = TextEditingController();
  final _passController = TextEditingController();
  final AuthService _authService = AuthService();

  bool _isLoading = false;
  String _errorMessage = '';

  void _submit() async {
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isLoading = true;
        _errorMessage = '';
      });

      final result = await _authService.login(
        username: _userController.text,
        password: _passController.text,
      );

      setState(() {
        _isLoading = false;
      });

      if (result['success']) {
        widget.onLoginSuccess(true, rol: result['rol']);
      } else {
        setState(() {
          _errorMessage = result['message'];
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        children: [
          TextFormField(
            controller: _userController,
            decoration: const InputDecoration(
              labelText: 'Nom d\'Usuari',
              border: OutlineInputBorder(),
            ),
            validator: (v) => v!.isEmpty ? 'Falta l\'usuari' : null,
          ),
          const SizedBox(height: 16),
          TextFormField(
            controller: _passController,
            obscureText: true,
            decoration: const InputDecoration(
              labelText: 'Contrasenya',
              border: OutlineInputBorder(),
            ),
            validator: (v) => v!.isEmpty ? 'Falta la contrasenya' : null,
          ),
          if (_errorMessage.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(
                _errorMessage,
                style: const TextStyle(color: Colors.red),
              ),
            ),
          const SizedBox(height: 20),
          _isLoading
              ? const CircularProgressIndicator()
              : ElevatedButton(
                  onPressed: _submit,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 40,
                      vertical: 15,
                    ),
                  ),
                  child: const Text('INICIAR SESSIÓ'),
                ),
        ],
      ),
    );
  }
}

// VISTA DE REGISTRO AMPLIADA

class RegisterView extends StatefulWidget {
  final VoidCallback onRegisterComplete;
  const RegisterView({required this.onRegisterComplete, super.key});

  @override
  State<RegisterView> createState() => _RegisterViewState();
}

class _RegisterViewState extends State<RegisterView> {
  final _formKey = GlobalKey<FormState>();
  final _authService = AuthService();

  //Controllers antics
  final _userCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _lastCtrl = TextEditingController();
  final _mailCtrl = TextEditingController();

  // Controllers nous
  final _edatCtrl = TextEditingController();
  String? _jocPreferitSeleccionat;
  String? _frequenciaSeleccionada;

  bool _isLoading = false;
  String _message = '';
  bool _isSuccess = false;

  final String passwordRegex =
      r'^(?=.*[A-Z])(?=.*[a-z])(?=.*\d)(?=.*[\$;\.\-_*]).{8,}$';

  // Llistes per als Dropdowns
  final List<String> opcionsJocs = [
    'Slot Machine (Escurabutxaques)',
    'Blackjack / Cartes',
    'Apostes Esportives',
    'Ruleta',
    'Altres',
  ];

  final List<String> opcionsFrequencia = [
    'Diàriament',
    'Diversos cops a la setmana',
    'Ocasionalment (Caps de setmana)',
    'Gairebé mai',
  ];

  void _submit() async {
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isLoading = true;
        _message = '';
      });

      // Enviem totes les dades al nou mètode register del AuthService
      final result = await _authService.register(
        username: _userCtrl.text,
        password: _passCtrl.text,
        firstName: _nameCtrl.text,
        lastName: _lastCtrl.text,
        email: _mailCtrl.text,
        edat: _edatCtrl.text,
        jocPreferit: _jocPreferitSeleccionat ?? 'No especificat',
        frequenciaJoc: _frequenciaSeleccionada ?? 'No especificat',
      );

      setState(() {
        _isLoading = false;
        _message = result['message'];
        _isSuccess = result['success'] == true;
      });

      if (result['success']) {
        await Future.delayed(const Duration(seconds: 5));
        widget.onRegisterComplete();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            "Dades Personals",
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: _userCtrl,
            decoration: const InputDecoration(
              labelText: 'Usuari',
              border: OutlineInputBorder(),
            ),
            validator: (v) => v!.isEmpty ? 'Obligatori' : null,
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: _nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Nom',
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) => v!.isEmpty ? 'Obligatori' : null,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextFormField(
                  controller: _lastCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Cognoms',
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) => v!.isEmpty ? 'Obligatori' : null,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                flex: 2,
                child: TextFormField(
                  controller: _mailCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) => !v!.contains('@') ? 'Email malament' : null,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 1,
                child: TextFormField(
                  controller: _edatCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Edat',
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) {
                    if (v == null || v.isEmpty) return 'Falta edat';
                    if (int.tryParse(v) == null) return 'Nombres';
                    return null;
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: _passCtrl,
            obscureText: true,
            decoration: const InputDecoration(
              labelText: 'Contrasenya',
              border: OutlineInputBorder(),
            ),
            validator: (v) {
              if (v!.isEmpty) return 'Obligatoria';
              if (!RegExp(passwordRegex).hasMatch(v)) {
                return "Falten majúscules, números o símbols";
              }
              return null;
            },
          ),

          const SizedBox(height: 25),
          const Text(
            "Hàbits de Joc",
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 10),

          // Nou camp: Joc Preferit
          DropdownButtonFormField<String>(
            decoration: const InputDecoration(
              labelText: 'Quin és el teu joc més freqüent?',
              border: OutlineInputBorder(),
            ),
            value: _jocPreferitSeleccionat,
            items: opcionsJocs.map((String value) {
              return DropdownMenuItem<String>(
                value: value,
                child: Text(value, style: const TextStyle(fontSize: 14)),
              );
            }).toList(),
            onChanged: (newValue) {
              setState(() {
                _jocPreferitSeleccionat = newValue;
              });
            },
            validator: (value) =>
                value == null ? 'Si us plau, tria una opció' : null,
          ),
          const SizedBox(height: 15),

          // Nou camp: Freqüència
          DropdownButtonFormField<String>(
            decoration: const InputDecoration(
              labelText: 'Amb quina freqüència jugues?',
              border: OutlineInputBorder(),
            ),
            value: _frequenciaSeleccionada,
            items: opcionsFrequencia.map((String value) {
              return DropdownMenuItem<String>(
                value: value,
                child: Text(value, style: const TextStyle(fontSize: 14)),
              );
            }).toList(),
            onChanged: (newValue) {
              setState(() {
                _frequenciaSeleccionada = newValue;
              });
            },
            validator: (value) =>
                value == null ? 'Si us plau, tria una opció' : null,
          ),

          if (_message.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 15),
              child: Text(
                _message,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: _isSuccess ? Colors.green : Colors.red,
                ),
              ),
            ),
          const SizedBox(height: 25),
          _isLoading
              ? const Center(child: CircularProgressIndicator())
              : ElevatedButton(
                  onPressed: _submit,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 15),
                  ),
                  child: const Text('COMPLETAR REGISTRE'),
                ),
        ],
      ),
    );
  }
}
