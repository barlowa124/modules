// Copyright (c) the nf-core community under an open-source MIT license.
// See https://github.com/nf-core/modules for full license, file patching instructions and upstream contributing.

process ENTREZDIRECT_ESUMMARY {
    tag "$meta.id"
    label 'process_single'

    conda "${moduleDir}/environment.yml"
    container "${workflow.containerEngine in ['singularity', 'apptainer'] && !task.ext.singularity_pull_docker_container
        ? 'https://community-cr-prod.seqera.io/docker/registry/v2/blobs/sha256/98/984779c742f0e99eb6fd00c978bab80c36afa47e42cc84f55ebd878079149de4/data'
        : 'community.wave.seqera.io/library/entrez-direct:26.0--8c35135301fd69ff'}"

    input:
    tuple val(meta), val(uid), path(uids_file)
    val database

    output:
    tuple val(meta), path("*.xml"), emit: xml
    tuple val("${task.process}"), val('ENTREZDIRECT'), eval('esummary -version 2>&1'), emit: versions_esummary, topic: versions

    when:
    task.ext.when == null || task.ext.when

    script:
    def args = task.ext.args ?: ''
    def prefix = task.ext.prefix ?: "${meta.id}"
    input = uids_file ? "-input ${uids_file}" : "-id ${uid}"
    if (!uid && !uids_file) error "No input. Valid input: an identifier or a .txt file with identifiers"
    if (uid && uids_file) error "Only one input is required: a single identifier or a .txt file with identifiers"
    """
    esummary \\
        $args \\
        -db $database \\
        $input > ${prefix}.xml

    """

    stub:
    def prefix = task.ext.prefix ?: "${meta.id}"
    if (!uid && !uids_file) error "No input. Valid input: an identifier or a .txt file with identifiers"
    if (uid && uids_file) error "Only one input is required: a single identifier or a .txt file with identifiers"
    """
    touch ${prefix}.xml

    """
}
