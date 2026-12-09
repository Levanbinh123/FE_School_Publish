class CreateClassRequest {
  final String name;

  const CreateClassRequest({required this.name});

  Map<String, dynamic> toJson() {
    return {'name': name};
  }
}
