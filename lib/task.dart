class Task {
  String task;
  String timestamp;
  bool isCompleted;

  Task({required this.task, required this.timestamp, this.isCompleted = false});

  Map<String, dynamic> toMap() {
    return {'task': task, 'timestamp': timestamp, 'isCompleted': isCompleted};
  }

  factory Task.fromMap(Map<String, dynamic> map) {
    return Task(
      task: map['task'],
      timestamp: map['timestamp'],
      isCompleted: map['isCompleted'],
    );
  }
}
