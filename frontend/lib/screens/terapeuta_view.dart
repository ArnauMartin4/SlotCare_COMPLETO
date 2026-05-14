import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'chat_screen.dart';
import '../services/auth_service.dart';

// Colors de la paleta per mantenir el disseny
const Color scDarkBg = Color(0xFF1E2329);
const Color scCardBg = Color(0xFF2A313C);
const Color scCyan = Color(0xFF00D0C5);
const Color scOrange = Color(0xFFFF9933);
const Color scGreen = Color(0xFF4ADE80); // <--- NOU: Color verd per a la càmera

class ListaChatsTerapeuta extends StatefulWidget {
  const ListaChatsTerapeuta({super.key});

  @override
  State<ListaChatsTerapeuta> createState() => _ListaChatsTerapeutaState();
}

class _ListaChatsTerapeutaState extends State<ListaChatsTerapeuta>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final AuthService _authService = AuthService();
  int? elMeuId;

  // L'enllaç fix de la sala de reunions del terapeuta
  // Pots canviar-lo pel teu propi enllaç de Google Meet, Zoom o Teams.
  final String enllacReunio = 'https://meet.google.com/new';

  @override
  void initState() {
    super.initState();
    // Creem 2 pestanyes (Pacients i Missatges)
    _tabController = TabController(length: 2, vsync: this);
    _carregarDades();
  }

  void _carregarDades() async {
    int? id = await _authService.getUserId();
    setState(() {
      elMeuId = id;
    });
  }

  // --- FUNCIÓ PER OBRIR LA VIDEOTRUCADA ---
  Future<void> _obrirVideotrucada() async {
    final Uri url = Uri.parse(enllacReunio);
    if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Error: No s'ha pogut obrir l'enllaç de la reunió"),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (elMeuId == null) {
      return const Center(child: CircularProgressIndicator(color: scCyan));
    }

    return Column(
      children: [
        Container(
          color: scCardBg,
          child: TabBar(
            controller: _tabController,
            indicatorColor: scCyan,
            labelColor: scCyan,
            unselectedLabelColor: Colors.grey,
            tabs: const [
              Tab(icon: Icon(Icons.people), text: "Els meus Pacients"),
              Tab(icon: Icon(Icons.chat), text: "Missatges"),
            ],
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [_buildLlistaPacients(), _buildLlistaMissatges()],
          ),
        ),
      ],
    );
  }

  // ---------- PESTANYA 1: PACIENTS I LÍMITS ----------
  Widget _buildLlistaPacients() {
    return FutureBuilder<List<dynamic>>(
      future: _authService.getMeusPacients(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: scCyan));
        }
        if (snapshot.hasError) {
          return Center(
            child: Text(
              "Error: ${snapshot.error}",
              style: const TextStyle(color: Colors.white),
            ),
          );
        }
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return const Center(
            child: Text(
              "Encara no tens pacients assignats.",
              style: TextStyle(color: Colors.white),
            ),
          );
        }

        final pacients = snapshot.data!;

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: pacients.length,
          itemBuilder: (context, index) {
            final p = pacients[index];
            return Card(
              color: scCardBg,
              margin: const EdgeInsets.only(bottom: 16),
              elevation: 4,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: scCyan.withOpacity(0.2),
                          child: const Icon(Icons.person, color: scCyan),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "${p['first_name']} ${p['last_name']}",
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                "Edat: ${p['edat'] ?? '?'} | Joc: ${p['joc_preferit'] ?? 'No especificat'}",
                                style: TextStyle(
                                  color: Colors.grey.shade400,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        ),
                        // NOU: BOTÓ DE VIDEOTRUCADA
                        IconButton(
                          icon: const Icon(
                            Icons.videocam,
                            color: scGreen,
                            size: 28,
                          ),
                          tooltip: "Iniciar Videotrucada",
                          onPressed: _obrirVideotrucada,
                        ),
                        // BOTÓ DE XAT
                        IconButton(
                          icon: const Icon(Icons.chat_bubble, color: scCyan),
                          tooltip: "Obrir xat",
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => ChatScreen(
                                  receptorId: p['id'],
                                  receptorNombre: p['username'],
                                ),
                              ),
                            ).then((_) => setState(() {}));
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Divider(color: Colors.white24, height: 1),
                    const SizedBox(height: 16),
                    const Text(
                      "Control de Temps Diari (minuts)",
                      style: TextStyle(
                        color: scOrange,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    // SLIDER DEL TERAPEUTA PER CANVIAR EL LÍMIT
                    _ControladorLimit(
                      pacientId: p['id'],
                      limitInicial: p['limit_temps_diari'] ?? 30,
                      authService: _authService,
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  // ---------- PESTANYA 2: XATS ----------
  Widget _buildLlistaMissatges() {
    return FutureBuilder<List<dynamic>>(
      future: _authService.getMissatges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: scCyan));
        }
        if (snapshot.hasError) {
          return Center(
            child: Text(
              "Error: ${snapshot.error}",
              style: const TextStyle(color: Colors.white),
            ),
          );
        }
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return const Center(
            child: Text(
              "Encara no tens missatges.",
              style: TextStyle(color: Colors.white),
            ),
          );
        }

        final totsElsMissatges = snapshot.data!;
        Map<int, dynamic> xatsAgrupats = {};
        for (var m in totsElsMissatges) {
          int altreId = (m['emisor'] == elMeuId) ? m['receptor'] : m['emisor'];
          xatsAgrupats[altreId] = m;
        }

        final llistaXats = xatsAgrupats.values.toList();

        return ListView.builder(
          itemCount: llistaXats.length,
          itemBuilder: (context, index) {
            final m = llistaXats[index];
            int altreUsuariId = (m['emisor'] == elMeuId)
                ? m['receptor']
                : m['emisor'];
            String altreUsuariNom = (m['emisor'] == elMeuId)
                ? m['receptor_username']
                : m['emisor_username'];

            return ListTile(
              leading: CircleAvatar(
                backgroundColor: scCyan.withOpacity(0.2),
                child: Text(
                  altreUsuariNom[0].toUpperCase(),
                  style: const TextStyle(
                    color: scCyan,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              title: Text(
                altreUsuariNom,
                style: const TextStyle(color: Colors.white),
              ),
              subtitle: Text(
                m['contenido'],
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: Colors.grey.shade400),
              ),
              trailing: const Icon(Icons.chevron_right, color: Colors.grey),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => ChatScreen(
                      receptorId: altreUsuariId,
                      receptorNombre: altreUsuariNom,
                    ),
                  ),
                ).then((_) => setState(() {}));
              },
            );
          },
        );
      },
    );
  }
}

// =========================================================================
// WIDGET ESPECIAL: COMPONENT SLIDER PER A GUARDAR RÀPIDAMENT A LA BASE DE DADES
// =========================================================================
class _ControladorLimit extends StatefulWidget {
  final int pacientId;
  final int limitInicial;
  final AuthService authService;

  const _ControladorLimit({
    required this.pacientId,
    required this.limitInicial,
    required this.authService,
  });

  @override
  State<_ControladorLimit> createState() => _ControladorLimitState();
}

class _ControladorLimitState extends State<_ControladorLimit> {
  late double _currentValue;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _currentValue = widget.limitInicial.toDouble();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 50,
          child: Text(
            "${_currentValue.toInt()} min",
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
        ),
        Expanded(
          child: Slider(
            value: _currentValue,
            min: 1,
            max: 120,
            divisions: 119,
            activeColor: scOrange,
            inactiveColor: Colors.black26,
            onChanged: (val) {
              setState(() {
                _currentValue = val;
              });
            },
            // Això s'executa quan el terapeuta deixa anar el dit del slider (envia a Django)
            onChangeEnd: (val) async {
              setState(() => _isSaving = true);
              bool ok = await widget.authService.actualitzarLimitPacient(
                widget.pacientId,
                val.toInt(),
              );
              setState(() => _isSaving = false);

              if (mounted) {
                if (ok) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text("Límit actualitzat al servidor!"),
                      backgroundColor: Colors.green,
                    ),
                  );
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text("Error al guardar el límit"),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              }
            },
          ),
        ),
        // Petit spinner de càrrega mentre guarda a la base de dades
        if (_isSaving)
          const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2, color: scOrange),
          ),
        if (!_isSaving) const SizedBox(width: 20, height: 20),
      ],
    );
  }
}
