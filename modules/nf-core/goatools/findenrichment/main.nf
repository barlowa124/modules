// Copyright (c) the nf-core community under an open-source MIT license.
// See https://github.com/nf-core/modules for full license, file patching instructions and upstream contributing.

process GOATOOLS_FINDENRICHMENT {
    tag "$meta.id"
    label 'process_single'

    conda "${moduleDir}/environment.yml"
    container "${workflow.containerEngine in ['singularity', 'apptainer'] && !task.ext.singularity_pull_docker_container
        ? 'https://community-cr-prod.seqera.io/docker/registry/v2/blobs/sha256/e7/e73cd8479d6bbb3f2d0b73f1e9b4c106dd04cba5cc9b9f9577f89c9d49257484/data'
        : 'community.wave.seqera.io/library/goatools_statsmodels:279e9dcf7324f2cf'}"

    input:
    tuple val(meta), path(study_list), path(population_list), path(annotation)
    path(obo)
    path(goslim)

    output:
    tuple val(meta), path("*.tsv"), emit: tsv, optional: true
    tuple val("${task.process}"), val('goatools'), eval("goatools --version"), topic: versions, emit: versions_goatools

    when:
    task.ext.when == null || task.ext.when

    script:
    def args = task.ext.args ?: ''
    def obo_arg = obo ? "--obo $obo" : ""
    def goslim_arg = goslim ? "--goslim $goslim" : ""
    def prefix = task.ext.prefix ?: "${meta.id}"
    """
    goatools \\
        find_enrichment \\
        $args \\
        $obo_arg \\
        $goslim_arg \\
        $study_list \\
        $population_list \\
        $annotation \\
        --outfile ${prefix}.tsv
    """

    stub:
    def args = task.ext.args ?: ''
    def prefix = task.ext.prefix ?: "${meta.id}"
    """
    echo $args

    touch ${prefix}.tsv
    """
}
