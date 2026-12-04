// Copyright (c) the nf-core community under an open-source MIT license.
// See https://github.com/nf-core/modules for full license, file patching instructions and upstream contributing.

process TESORTER {
    tag "$meta.id"
    label 'process_high'

    conda "${moduleDir}/environment.yml"
    container "${workflow.containerEngine in ['singularity', 'apptainer'] && !task.ext.singularity_pull_docker_container
        ? 'https://community-cr-prod.seqera.io/docker/registry/v2/blobs/sha256/1f/1fb4e68ec19add768e42ba26d82d0eefed75821986e8f51a8d59d8413bb7651e/data'
        : 'community.wave.seqera.io/library/tesorter_python:c00197309b7926d5'}"

    input:
    tuple val(meta), path(fasta)
    tuple val(meta2), path(db_hmm)

    output:
    tuple val(meta), path("*.domtbl"), emit: domtbl
    tuple val(meta), path("*.dom.faa"), emit: dom_faa
    tuple val(meta), path("*.dom.tsv"), emit: dom_tsv
    tuple val(meta), path("*.dom.gff3"), emit: dom_gff3
    tuple val(meta), path("*.cls.tsv"), emit: cls_tsv, optional: true
    tuple val(meta), path("*.cls.lib"), emit: cls_lib, optional: true
    tuple val(meta), path("*.cls.pep"), emit: cls_pep, optional: true
    tuple val("${task.process}"), val('TEsorter'), eval('TEsorter -v'), emit: versions_tesorter, topic: versions

    when:
    task.ext.when == null || task.ext.when

    script:
    def args        = task.ext.args ?: ''
    def prefix      = task.ext.prefix ?: "${meta.id}"
    def db_hmm_arg  = db_hmm ? "--db-hmm $db_hmm" : ''
    """
    TEsorter \\
        $db_hmm_arg \\
        --processors $task.cpus \\
        -pre $prefix \\
        $args \\
        $fasta
    """

    stub:
    def args        = task.ext.args ?: ''
    def prefix      = task.ext.prefix ?: "${meta.id}"
    def touch_opts  = ( ! args.contains('-genome') ) ? 'Yes' : 'No'
    """
    touch ${prefix}.domtbl
    touch ${prefix}.dom.faa
    touch ${prefix}.dom.tsv
    touch ${prefix}.dom.gff3

    if [ "$touch_opts" = "Yes" ]; then
        touch ${prefix}.cls.tsv
        touch ${prefix}.cls.lib
        touch ${prefix}.cls.pep
    fi
    """
}
