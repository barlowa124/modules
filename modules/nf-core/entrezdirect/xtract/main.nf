// Copyright (c) the nf-core community under an open-source MIT license.
// See https://github.com/nf-core/modules for full license, file patching instructions and upstream contributing.

process ENTREZDIRECT_XTRACT {
    tag "$meta.id"
    label 'process_single'

    conda "${moduleDir}/environment.yml"
    container "${workflow.containerEngine in ['singularity', 'apptainer'] && !task.ext.singularity_pull_docker_container
        ? 'https://community-cr-prod.seqera.io/docker/registry/v2/blobs/sha256/98/984779c742f0e99eb6fd00c978bab80c36afa47e42cc84f55ebd878079149de4/data'
        : 'community.wave.seqera.io/library/entrez-direct:26.0--8c35135301fd69ff'}"

    input:
    tuple val(meta), path(xml_input)
    val pattern
    val element
    val sep

    output:
    tuple val(meta), path("*.txt"), emit: txt
    tuple val("${task.process}"), val('xtract'), eval('xtract -version 2>&1'), emit: versions_xtract, topic: versions

    when:
    task.ext.when == null || task.ext.when

    script:
    def args = task.ext.args ?: ''
    def prefix = task.ext.prefix ?: "${meta.id}"
    """
    cat $xml_input | xtract \\
        -pattern $pattern \\
        -tab $sep \\
        -element $element \\
        $args \\
        > ${prefix}.txt

    """

    stub:
    def prefix = task.ext.prefix ?: "${meta.id}"
    """
    touch ${prefix}.txt

    """
}
