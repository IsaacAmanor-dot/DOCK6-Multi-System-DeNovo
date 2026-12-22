#!/bin/bash
# All experiment settings are defined here.
CONFIG_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WORK_ROOT="${CONFIG_DIR}"
SCRIPTS_DIR="${WORK_ROOT}/zzz.scripts"
RESULTS_DIR="${WORK_ROOT}/zzz.results"
ANALYSIS_DIR="${WORK_ROOT}/zzz.analysis"
PLOT_DIR="${ANALYSIS_DIR}/plot"

# One receptor and DOCK installation.
SYSTEM_NAME="1O86"
SYSTEM_ROOT="/gpfs/projects/rizzo/iamanor/Systems_and_Library_Files/001_Systems_Files/004_One_System"
SYSTEM_DIR="${SYSTEM_ROOT}/${SYSTEM_NAME}"
SPHERE_FILE="${SYSTEM_DIR}/${SYSTEM_NAME}.rec.clust.close.sph"
GRID_PREFIX="${SYSTEM_DIR}/${SYSTEM_NAME}.rec"
HMS_REF_FILE="${SYSTEM_DIR}/${SYSTEM_NAME}.lig.am1bcc.mol2"

DOCK_BIN="/gpfs/projects/rizzo/iamanor/DOCK6_Development/Similarity_Island/dock6_si_614_mpi/bin/dock6"

DN_LIBRARY_ROOT="/gpfs/projects/rizzo/iamanor/Systems_and_Library_Files/003_Libraries/DOCK_DN_Generic_Library/DOCK6.13_Library"
SCAFFOLD_LIBRARY="${DN_LIBRARY_ROOT}/fraglib_scaffold.mol2"
LINKER_LIBRARY="${DN_LIBRARY_ROOT}/fraglib_linker.mol2"
SIDECHAIN_LIBRARY="${DN_LIBRARY_ROOT}/fraglib_sidechain.mol2"
TORENV_TABLE="${DN_LIBRARY_ROOT}/fraglib_torenv.dat"

DOCK_PARAMS="/gpfs/projects/rizzo/iamanor/my_build/dock6.13/parameters"
VDW_DEFN_FILE="${DOCK_PARAMS}/vdw_de_novo.defn"
FLEX_DEFN_FILE="${DOCK_PARAMS}/flex.defn"
FLEX_DRIVE_FILE="${DOCK_PARAMS}/flex_drive.tbl"

# Output locations.
RUN_DIR="${RESULTS_DIR}/${SYSTEM_NAME}"
RUN_INPUT="${RUN_DIR}/Vox_DN.in"
RUN_OUTPUT="${RUN_DIR}/DN.out"
DN_PREFIX="System_DN"
FINAL_MOL2="${RUN_DIR}/${DN_PREFIX}.completed.denovo_build.mol2"

# Job and analysis settings.
EXPECTED_ANCHORS=382
SLURM_PARTITION="extended-40core"
SLURM_TIME="7-00:00:00"
SLURM_CPUS=1
SLURM_MEM="32G"
ANALYSIS_TIME="04:00:00"
ANALYSIS_MEM="8G"
KDE_SAMPLE_SIZE=30000
KDE_RANDOM_SEED=382

# Scientific input from Vox_DN.in, with 382 anchors.
# Starting fragments come from the three fragment libraries.
DN_INPUT_TEMPLATE=$(cat <<DN_INPUT_END
conformer_search_type                                      denovo
dn_fraglib_scaffold_file                                  ${SCAFFOLD_LIBRARY}
dn_fraglib_linker_file                                    ${LINKER_LIBRARY}
dn_fraglib_sidechain_file                                 ${SIDECHAIN_LIBRARY}
dn_user_specified_anchor                                  no
dn_torenv_table                                           ${TORENV_TABLE}
dn_bias_torsions                                          no
dn_name_identifier                                        denovo
dn_sampling_method                                        graph
dn_graph_max_picks                                        50
dn_graph_breadth                                          5
dn_graph_depth                                            3
dn_graph_temperature                                      100.0
dn_bias_with_fragments                                    no
dn_pruning_conformer_score_cutoff                         100.0
dn_pruning_conformer_score_scaling_factor                 2.0
dn_pruning_clustering_cutoff                              100.0
dn_remove_duplicates                                      yes
dn_max_duplicates_per_mol                                 0
dn_write_pruned_duplicates                                no
dn_advanced_pruning                                       yes
dn_prune_initial_sample                                   yes
dn_sample_torsions                                        yes
dn_prune_individual_torsions                              yes
dn_prune_combined_torsions                                yes
dn_random_root_selection                                  no
dn_mol_wt_cutoff_type                                     soft
dn_upper_constraint_mol_wt                                750
dn_lower_constraint_mol_wt                                100
dn_mol_wt_std_dev                                         35.0
dn_constraint_rot_bon                                     15
dn_constraint_formal_charge                               2.0
dn_heur_unmatched_num                                     1
dn_heur_matched_rmsd                                      2.0
dn_unique_anchors                                         ${EXPECTED_ANCHORS}
dn_max_grow_layers                                        9
dn_max_root_size                                          50
dn_max_layer_size                                         50
dn_max_current_aps                                        5
dn_max_scaffolds_per_layer                                1
dn_max_successful_att_per_root                            50000
dn_write_checkpoints                                      no
dn_write_prune_dump                                       no
dn_write_orients                                          no
dn_write_growth_trees                                     no
dn_output_prefix                                          ${DN_PREFIX}
use_internal_energy                                       yes
internal_energy_rep_exp                                   12
internal_energy_cutoff                                    100.0
use_database_filter                                       no
orient_ligand                                             yes
automated_matching                                        yes
use_fast_small_matching                                   no
receptor_site_file                                        ${SPHERE_FILE}
max_orientations                                          1000
critical_points                                           no
chemical_matching                                         no
use_ligand_spheres                                        no
bump_filter                                               no
score_molecules                                           yes
contact_score_primary                                     no
grid_score_primary                                        no
gist_score_primary                                        no
DistJoin_score_primary                                    no
multigrid_score_primary                                   no
dock3.5_score_primary                                     no
continuous_score_primary                                  no
footprint_similarity_score_primary                        no
pharmacophore_score_primary                               no
hbond_score_primary                                       no
internal_energy_score_primary                             no
descriptor_score_primary                                  yes
descriptor_use_grid_score                                 yes
descriptor_use_grid_lig_efficiency                        no
descriptor_use_pharmacophore_score                         no
descriptor_use_tanimoto                                   no
descriptor_use_hungarian                                  yes
descriptor_use_volume_overlap                             no
descriptor_use_gist                                       no
descriptor_use_distjoin                                   no
descriptor_use_internal_energy                            no
descriptor_use_dock3.5                                    no
descriptor_grid_score_rep_rad_scale                       1
descriptor_grid_score_vdw_scale                           1
descriptor_grid_score_es_scale                            1
descriptor_grid_score_grid_prefix                         ${GRID_PREFIX}
descriptor_hms_score_ref_filename                         ${HMS_REF_FILE}
descriptor_hms_score_matching_coeff                       -2
descriptor_hms_score_rmsd_coeff                           6
descriptor_weight_grid_score                              1
descriptor_weight_hms_score                               1
minimize_ligand                                           yes
minimize_anchor                                           yes
minimize_flexible_growth                                  yes
use_advanced_simplex_parameters                           no
simplex_max_cycles                                        1
simplex_score_converge                                    0.1
simplex_cycle_converge                                    1.0
simplex_trans_step                                        1.0
simplex_rot_step                                          0.1
simplex_tors_step                                         10.0
simplex_anchor_max_iterations                             500
simplex_grow_max_iterations                               500
simplex_grow_tors_premin_iterations                       0
simplex_final_min                                         no
simplex_random_seed                                       0
simplex_restraint_min                                     no
simplex_restraint_min_torsions                            no
atom_model                                                all
vdw_defn_file                                             ${VDW_DEFN_FILE}
flex_defn_file                                            ${FLEX_DEFN_FILE}
flex_drive_file                                           ${FLEX_DRIVE_FILE}
DN_INPUT_END
)
