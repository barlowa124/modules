// Copyright (c) the nf-core community under an open-source MIT license.
// See https://github.com/nf-core/modules for full license, file patching instructions and upstream contributing.

process CELLBENDER_REMOVEBACKGROUND {
    tag "$meta.id"
    label 'process_medium'
    label 'process_long'
    label 'process_gpu'

    conda "${moduleDir}/environment.yml"
    container "${workflow.containerEngine in ['singularity', 'apptainer'] && !task.ext.singularity_pull_docker_container
        ? 'https://community-cr-prod.seqera.io/docker/registry/v2/blobs/sha256/ba/ba08546563fce93590f0d904b9593ce4e1ec218cb9e593c6a52e762036e92ec4/data'
        : 'community.wave.seqera.io/library/cellbender_webcolors:7086f1163ff0c23c'}"

    input:
    tuple val(meta), path(h5ad)

    output:
    tuple val(meta), path("${prefix}.h5")               , emit: h5
    tuple val(meta), path("${prefix}_filtered.h5")      , emit: filtered_h5
    tuple val(meta), path("${prefix}_posterior.h5")     , emit: posterior_h5
    tuple val(meta), path("${prefix}_cell_barcodes.csv"), emit: barcodes
    tuple val(meta), path("${prefix}_metrics.csv")      , emit: metrics
    tuple val(meta), path("${prefix}_report.html")      , emit: report, optional: true
    tuple val(meta), path("${prefix}.pdf")              , emit: pdf
    tuple val(meta), path("${prefix}.log")              , emit: log
    tuple val(meta), path("ckpt.tar.gz")                , emit: checkpoint
    tuple val("${task.process}"), val('cellbender'), eval('cellbender --version'), emit: versions_cellbender, topic: versions

    when:
        task.ext.when == null || task.ext.when
    script:
        prefix = task.ext.prefix ?: "${meta.id}"
        args = task.ext.args ?: ""
        use_gpu = task.accelerator ? "--cuda" : ""
        """
        TMPDIR=. cellbender remove-background \
            ${args} \
            --cpu-threads ${task.cpus} \
            ${use_gpu} \
            --input ${h5ad} \
            --output ${prefix}.h5
        """

    stub:
        prefix = task.ext.prefix ?: "${meta.id}"
        """
        touch "${prefix}.h5"
        touch "${prefix}_filtered.h5"
        touch "${prefix}_posterior.h5"
        touch "${prefix}_cell_barcodes.csv"
        touch "${prefix}_metrics.csv"
        touch "${prefix}_report.html"
        touch "${prefix}.pdf"
        touch "${prefix}.log"
        echo "" | gzip > ckpt.tar.gz
        """
}
