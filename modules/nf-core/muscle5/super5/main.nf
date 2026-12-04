// Copyright (c) the nf-core community under an open-source MIT license.
// See https://github.com/nf-core/modules for full license, file patching instructions and upstream contributing.

process MUSCLE5_SUPER5 {
    tag "$meta.id"
    label 'process_medium'
    conda "${moduleDir}/environment.yml"
    container "${workflow.containerEngine in ['singularity', 'apptainer'] && !task.ext.singularity_pull_docker_container
        ? 'https://community-cr-prod.seqera.io/docker/registry/v2/blobs/sha256/70/709865d45d9e6e4bb83b8a5ccfec197b91de0f2b783a58df00f98aee5e35865e/data'
        : 'community.wave.seqera.io/library/muscle_pigz:37f1fab06ffe20ab'}"

    input:
    tuple val(meta), path(fasta)
    val(compress)

    output:
    tuple val(meta), path("*.aln{.gz,}"), emit: alignment
    tuple val("${task.process}"), val('muscle'), eval('muscle -version | head -n 1 | cut -d " " -f 2 | sed "s/.linux64//"'), emit: versions_muscle, topic: versions
    tuple val("${task.process}"), val('pigz'), eval('pigz --version 2>&1 | sed "s/^.*pigz[[:space:]]*//"'), emit: versions_pigz, topic: versions

    when:
    task.ext.when == null || task.ext.when

    script:
    def args = task.ext.args ?: ''
    def prefix = task.ext.prefix ?: "${meta.id}"
    prefix = args.contains('-perm all') ? "${prefix}@" : "${prefix}"
    def write_output = (compress && !args.contains('-perm all')) ? " -output >(pigz -cp ${task.cpus} > ${prefix}.aln.gz)" : "-output ${prefix}.aln"
    // muscle internally expands the shell pipe to a file descriptor of the form /dev/fd/<id>
    // this causes it to fail, unless -output is left at the end of the call
    // see also clustalo/align
    // using >() is necessary to preserve the return value,
    // so nextflow knows to display an error when it failed
    """
    muscle \\
        -super5 ${fasta} \\
        ${args} \\
        -threads ${task.cpus} \\
        $write_output


    # output may be multiple files if -perm all is set
    # compress these individually if set to compress output
    if ${args.contains('-perm all') && compress}; then
        pigz -p ${task.cpus} *.aln
    fi
    """

    stub:
    def prefix = task.ext.prefix ?: "${meta.id}"
    """
    touch ${prefix}.aln${compress ? '.gz' : ''}
    """
}
