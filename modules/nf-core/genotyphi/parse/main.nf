// Copyright (c) the nf-core community under an open-source MIT license.
// See https://github.com/nf-core/modules for full license, file patching instructions and upstream contributing.

process GENOTYPHI_PARSE {
    tag "$meta.id"
    label 'process_low'

    conda "${moduleDir}/environment.yml"
    container "${workflow.containerEngine in ['singularity', 'apptainer'] && !task.ext.singularity_pull_docker_container
        ? 'https://community-cr-prod.seqera.io/docker/registry/v2/blobs/sha256/3c/3cc446848ee5bfbe9038e9fa5120adcca07bb078be03e70af12565cd50ab8b68/data'
        : 'community.wave.seqera.io/library/genotyphi:2.0--b756b7b30f1727dd'}"

    input:
    tuple val(meta), path(json)

    output:
    tuple val(meta), path("*.tsv"), emit: tsv
    tuple val("${task.process}"), val('genotyphi'), eval("genotyphi --version |& sed 's/^.*GenoTyphi v//'"), emit: versions_genotyphi, topic: versions

    when:
    task.ext.when == null || task.ext.when

    script:
    def prefix = task.ext.prefix ?: "${meta.id}"

    """
    parse_typhi_mykrobe.py \\
        --jsons $json \\
        --prefix ${prefix}
    """

    stub:
    def prefix = task.ext.prefix ?: "${meta.id}"

    """
    touch ${prefix}.tsv
    """
}
