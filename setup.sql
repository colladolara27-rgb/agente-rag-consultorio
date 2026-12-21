-- Base vectorial del consultorio (Supabase + pgvector)
-- Embeddings: bge-m3 (Ollama), 1024 dimensiones

create extension if not exists vector;

create table documents (
  id bigserial primary key,
  content text,          -- texto del fragmento
  metadata jsonb,        -- origen del fragmento (líneas del documento)
  embedding vector(1024) -- vector generado con bge-m3
);

-- Búsqueda por similitud de coseno (la usa el nodo Supabase Vector Store)
create function match_documents (
  query_embedding vector(1024),
  match_count int default null,
  filter jsonb default '{}'
) returns table (id bigint, content text, metadata jsonb, similarity float)
language plpgsql as $$
#variable_conflict use_column
begin
  return query
  select id, content, metadata, 1 - (documents.embedding <=> query_embedding) as similarity
  from documents
  where metadata @> filter
  order by documents.embedding <=> query_embedding
  limit match_count;
end;
$$;

-- Seguridad: RLS activado y sin políticas públicas.
-- n8n se conecta con la clave secreta, guardada solo como credencial.
alter table documents enable row level security;
