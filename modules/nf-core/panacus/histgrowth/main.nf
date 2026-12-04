// Copyright (c) the nf-core community under an open-source MIT license.
// See https://github.com/nf-core/modules for full license, file patching instructions and upstream contributing.

process PANACUS_HISTGROWTH {
    tag "${meta.id}"
    label 'process_single'

    conda "${moduleDir}/environment.yml"
    container "${workflow.containerEngine in ['singularity', 'apptainer'] && !task.ext.singularity_pull_docker_container
        ? 'https://community-cr-prod.seqera.io/docker/registry/v2/blobs/sha256/89/89bb157c1e258072dc3710626fec30f870e4d294c8bbe352c682e189c1edc4b9/data'
        : 'community.wave.seqera.io/library/panacus:0.5.3--5541c244927d2396'}"

    input:
    tuple val(meta), path(gfa)
    path bed_subset
    path bed_exclude
    path tsv_groupby

    output:
    tuple val(meta), path("*.{tsv,html}"), emit: tsv
    tuple val("${task.process}"), val('panacus'), eval("panacus --version | sed 's/panacus //'") , emit: versions_panacus, topic: versions

    when:
    task.ext.when == null || task.ext.when

    script:
    def args = task.ext.args ?: ''
    def prefix = task.ext.prefix ?: "${meta.id}"
    def extension = args.contains("--output-format table") || args.contains("-o table")
        ? "tsv"
        : args.contains("--output-format html") || args.contains("-o html")
            ? "html"
            : "tsv"
    def subset_query = bed_subset ? "--subset ${bed_subset}" : ""
    def exclude_query = bed_exclude ? "--exclude ${bed_exclude}" : ""
    def groupby_query = tsv_groupby ? "--groupby ${tsv_groupby}" : ""
    """
    panacus \\
        histgrowth \\
        ${args} \\
        ${subset_query} \\
        ${exclude_query} \\
        ${groupby_query} \\
        --threads ${task.cpus} \\
        ${gfa} > ${prefix}.${extension}
    """

    stub:
    def args = task.ext.args ?: ''
    def prefix = task.ext.prefix ?: "${meta.id}"
    def extension = args.contains("--output-format table") || args.contains("-o table")
        ? "tsv"
        : args.contains("--output-format html") || args.contains("-o html")
            ? "html"
            : "tsv"
    """
    touch ${prefix}.${extension}
    """
}
