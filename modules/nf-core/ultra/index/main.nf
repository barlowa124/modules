// Copyright (c) the nf-core community under an open-source MIT license.
// See https://github.com/nf-core/modules for full license, file patching instructions and upstream contributing.

process ULTRA_INDEX {
    tag "${meta.id}"
    label 'process_low'

    conda "${moduleDir}/environment.yml"
    container "${workflow.containerEngine in ['singularity', 'apptainer'] && !task.ext.singularity_pull_docker_container
        ? 'https://community-cr-prod.seqera.io/docker/registry/v2/blobs/sha256/66/662cc1dfc57d5b2cdf34182d884952b216cd93f3784ece00226b08c38d39cd1f/data'
        : 'community.wave.seqera.io/library/gffutils_samtools_ultra_bioinformatics_python_sqlite:75bb40e06f8ec58b'}"

    input:
    tuple val(meta), path(fasta)
    tuple val(meta2), path(gtf)

    output:
    tuple val(meta), path("*.db"), emit: database
    tuple val(meta), path("*.pickle"), emit: pickle
    tuple val("${task.process}"), val('ultra'), eval("uLTRA --version | sed 's/uLTRA //'"), emit: versions_ultra, topic: versions
    tuple val("${task.process}"), val('gffutils'), eval("python -c 'import gffutils; print(gffutils.__version__)'"), emit: versions_gffutils, topic: versions
    tuple val("${task.process}"), val('sqlite'), eval("python -c 'import sqlite3; print(sqlite3.sqlite_version)'"), emit: versions_sqlite, topic: versions

    when:
    task.ext.when == null || task.ext.when

    script:
    def args = task.ext.args   ?: ''
    """
    uLTRA \\
        index \\
        ${args} \\
        ${fasta} \\
        ${gtf} \\
        ./
    """

    stub:
    """
    touch database.db
    touch all_splice_pairs_annotations.pickle
    touch all_splice_sites_annotations.pickle
    touch chr_to_id.pickle
    touch exon_choordinates_to_id.pickle
    touch flank_choordinates.pickle
    touch gene_to_small_segments.pickle
    touch id_to_chr.pickle
    touch max_intron_chr.pickle
    touch parts_to_segments.pickle
    touch ref_exon_sequences.pickle
    touch ref_flank_sequences.pickle
    touch ref_part_sequences.pickle
    touch ref_segment_sequences.pickle
    touch refs_id_lengths.pickle
    touch refs_lengths.pickle
    touch segment_id_to_choordinates.pickle
    touch segment_to_gene.pickle
    touch segment_to_ref.pickle
    touch splices_to_transcripts.pickle
    touch transcripts_to_splices.pickle
    """
}
