import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import '../../services/notification_service.dart';

class StudentHubScreen extends StatefulWidget {
  const StudentHubScreen({super.key});

  @override
  State<StudentHubScreen> createState() => _StudentHubScreenState();
}

class _StudentHubScreenState extends State<StudentHubScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final user = FirebaseAuth.instance.currentUser;
  final List<String> daysOfWeek = [
    "Monday",
    "Tuesday",
    "Wednesday",
    "Thursday",
    "Friday",
    "Saturday",
    "Sunday",
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F0F13),
      appBar: AppBar(
        title: const Text(
          "Student Planner",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFFB31217),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          tabs: const [
            Tab(icon: Icon(Icons.school), text: "Timetable"),
            Tab(icon: Icon(Icons.assignment), text: "Assignments"),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [_buildTimetableTab(), _buildAssignmentsTab()],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.green,
        onPressed: _showAddOptions,
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  // --- 📅 TIMETABLE TAB (Grouped by Day) ---
  Widget _buildTimetableTab() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('timetables')
          .where('uid', isEqualTo: user?.uid)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData)
          return const Center(
            child: CircularProgressIndicator(color: Colors.red),
          );

        final allDocs = snapshot.data!.docs;
        if (allDocs.isEmpty)
          return const Center(
            child: Text(
              "No lectures added",
              style: TextStyle(color: Colors.white24),
            ),
          );

        return ListView(
          padding: const EdgeInsets.all(10),
          children: daysOfWeek.map((day) {
            final dayLectures = allDocs
                .where((doc) => doc['day'] == day)
                .toList();
            if (dayLectures.isEmpty) return const SizedBox();

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 8,
                    horizontal: 5,
                  ),
                  child: Text(
                    day.toUpperCase(),
                    style: const TextStyle(
                      color: Colors.redAccent,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.2,
                    ),
                  ),
                ),
                ...dayLectures.map((doc) => _buildLectureCard(doc)),
                const Divider(color: Colors.white10),
              ],
            );
          }).toList(),
        );
      },
    );
  }

  Widget _buildLectureCard(QueryDocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Card(
      color: const Color(0xFF1B1B22),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: ListTile(
        title: Text(
          data['subject'],
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Text(
          data['time'],
          style: const TextStyle(color: Colors.white54),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.edit, color: Colors.blueAccent, size: 20),
              onPressed: () => _showAddLectureDialog(editDoc: doc),
            ),
            IconButton(
              icon: const Icon(Icons.delete, color: Colors.white24, size: 20),
              onPressed: () => doc.reference.delete(),
            ),
          ],
        ),
      ),
    );
  }

  // --- 📝 ASSIGNMENTS TAB ---
  Widget _buildAssignmentsTab() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('assignments')
          .where('uid', isEqualTo: user?.uid)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData)
          return const Center(child: CircularProgressIndicator());

        final docs = snapshot.data!.docs;
        if (docs.isEmpty)
          return const Center(
            child: Text(
              "No assignments yet",
              style: TextStyle(color: Colors.white24),
            ),
          );

        return ListView.builder(
          itemCount: docs.length,
          itemBuilder: (context, index) {
            final data = docs[index].data() as Map<String, dynamic>;
            DateTime deadline = (data['deadline'] as Timestamp).toDate();

            return Card(
              color: const Color(0xFF1B1B22),
              margin: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
              child: ExpansionTile(
                iconColor: Colors.orange,
                collapsedIconColor: Colors.white30,
                leading: const CircleAvatar(
                  backgroundColor: Colors.orange,
                  child: Icon(Icons.task, color: Colors.white, size: 20),
                ),
                title: Text(
                  data['title'],
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                subtitle: Text(
                  "Subject: ${data['subject']} | Due: ${DateFormat('MMM dd').format(deadline)}",
                  style: const TextStyle(color: Colors.white54, fontSize: 11),
                ),
                children: [
                  Padding(
                    padding: const EdgeInsets.all(15.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          "Description:",
                          style: TextStyle(
                            color: Colors.orange,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                        Text(
                          data['description'] ?? "No details provided",
                          style: const TextStyle(color: Colors.white70),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            TextButton.icon(
                              icon: const Icon(Icons.edit),
                              label: const Text("Edit"),
                              onPressed: () => _showAddAssignmentDialog(
                                editDoc: docs[index],
                              ),
                            ),
                            TextButton.icon(
                              icon: const Icon(Icons.delete, color: Colors.red),
                              label: const Text("Delete"),
                              onPressed: () => docs[index].reference.delete(),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  // --- 🛠️ DIALOGS ---

  void _showAddOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1B1B22),
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.school, color: Colors.red),
            title: const Text(
              "Add Lecture",
              style: TextStyle(color: Colors.white),
            ),
            onTap: () {
              Navigator.pop(context);
              _showAddLectureDialog();
            },
          ),
          ListTile(
            leading: const Icon(Icons.assignment, color: Colors.orange),
            title: const Text(
              "Add Assignment",
              style: TextStyle(color: Colors.white),
            ),
            onTap: () {
              Navigator.pop(context);
              _showAddAssignmentDialog();
            },
          ),
        ],
      ),
    );
  }

  void _showAddLectureDialog({DocumentSnapshot? editDoc}) async {
    String subject = editDoc != null ? editDoc['subject'] : "";
    String day = editDoc != null ? editDoc['day'] : "Monday";
    TimeOfDay time = TimeOfDay.now();

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: const Color(0xFF1B1B22),
          title: Text(
            editDoc == null ? "New Lecture" : "Edit Lecture",
            style: const TextStyle(color: Colors.white),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: TextEditingController(text: subject),
                onChanged: (val) => subject = val,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(hintText: "Subject Name"),
              ),
              DropdownButton<String>(
                value: day,
                dropdownColor: const Color(0xFF1B1B22),
                isExpanded: true,
                items: daysOfWeek
                    .map(
                      (d) => DropdownMenuItem(
                        value: d,
                        child: Text(
                          d,
                          style: const TextStyle(color: Colors.white),
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (val) => setDialogState(() => day = val!),
              ),
              ListTile(
                title: Text(
                  "Time: ${time.format(context)}",
                  style: const TextStyle(color: Colors.white),
                ),
                onTap: () async {
                  final t = await showTimePicker(
                    context: context,
                    initialTime: time,
                  );
                  if (t != null) setDialogState(() => time = t);
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("CANCEL"),
            ),
            ElevatedButton(
              onPressed: () {
                _saveLecture(subject, day, time, editDoc?.id);
                Navigator.pop(context);
              },
              child: const Text("SAVE"),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddAssignmentDialog({DocumentSnapshot? editDoc}) async {
    String title = editDoc != null ? editDoc['title'] : "";
    String subject = editDoc != null ? editDoc['subject'] : "";
    String desc = editDoc != null ? editDoc['description'] : "";
    DateTime deadline = editDoc != null
        ? (editDoc['deadline'] as Timestamp).toDate()
        : DateTime.now();

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: const Color(0xFF1B1B22),
          title: Text(
            editDoc == null ? "New Assignment" : "Edit Assignment",
            style: const TextStyle(color: Colors.white),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: TextEditingController(text: subject),
                  onChanged: (val) => subject = val,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    hintText: "Subject (e.g. IT)",
                  ),
                ),
                TextField(
                  controller: TextEditingController(text: title),
                  onChanged: (val) => title = val,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    hintText: "Assignment Title",
                  ),
                ),
                TextField(
                  controller: TextEditingController(text: desc),
                  onChanged: (val) => desc = val,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    hintText: "Short Description",
                  ),
                  maxLines: 2,
                ),
                ListTile(
                  title: Text(
                    "Date: ${DateFormat('yyyy-MM-dd').format(deadline)}",
                    style: const TextStyle(color: Colors.white, fontSize: 14),
                  ),
                  trailing: const Icon(
                    Icons.calendar_month,
                    color: Colors.orange,
                  ),
                  onTap: () async {
                    final d = await showDatePicker(
                      context: context,
                      initialDate: deadline,
                      firstDate: DateTime.now(),
                      lastDate: DateTime(2100),
                    );
                    if (d != null) setDialogState(() => deadline = d);
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("CANCEL"),
            ),
            ElevatedButton(
              onPressed: () {
                _saveAssignment(title, subject, desc, deadline, editDoc?.id);
                Navigator.pop(context);
              },
              child: const Text("SAVE"),
            ),
          ],
        ),
      ),
    );
  }

  // --- 💾 DATABASE SAVING ---

  void _saveLecture(
    String subject,
    String day,
    TimeOfDay time,
    String? docId,
  ) async {
    if (subject.isEmpty) return;
    Map<String, dynamic> data = {
      'uid': user?.uid,
      'subject': subject,
      'day': day,
      'time': time.format(context),
      'updatedAt': FieldValue.serverTimestamp(),
    };

    if (docId == null) {
      await FirebaseFirestore.instance.collection('timetables').add(data);
    } else {
      await FirebaseFirestore.instance
          .collection('timetables')
          .doc(docId)
          .update(data);
    }
  }

  void _saveAssignment(
    String title,
    String subject,
    String desc,
    DateTime deadline,
    String? docId,
  ) async {
    if (title.isEmpty) return;
    Map<String, dynamic> data = {
      'uid': user?.uid,
      'title': title,
      'subject': subject,
      'description': desc,
      'deadline': Timestamp.fromDate(deadline),
      'updatedAt': FieldValue.serverTimestamp(),
    };

    if (docId == null) {
      await FirebaseFirestore.instance.collection('assignments').add(data);
    } else {
      await FirebaseFirestore.instance
          .collection('assignments')
          .doc(docId)
          .update(data);
    }

    // දිනකට කලින් Alarm සෙට් කිරීම
    await NotificationService.scheduleAlarm(
      id: deadline.millisecondsSinceEpoch ~/ 1000,
      title: "Assignment Reminder! ⏳",
      body: "$title for $subject is due tomorrow.",
      scheduledTime: deadline,
    );
  }
}
