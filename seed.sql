INSERT INTO roles (nombre, descripcion) VALUES
('USUARIO_PERSONAL', 'Usuario que usa la plataforma para autogestion'),
('PACIENTE', 'Paciente monitoreado por la plataforma'),
('CUIDADOR', 'Cuidador vinculado a un paciente'),
('MEDICO', 'Profesional de salud vinculado a un paciente')
ON CONFLICT (nombre) DO NOTHING;