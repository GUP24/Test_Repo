CREATE PROCEDURE stage.sp_JobLogic_pb_Farmington
        ( 
		        @intEmployersID  as int, 
		        @intJobsID    as int, 
		        @intLogLoadID  as int, 
		        @intTestMode  as int, 
		        @intAuditMode  as int, 
		        @intTrackChanges  as int 
        ) 


AS


/******************************************************************
Purpose :	This Proc will run Job specific logic for the 
			Farmington Query data feed for the employer specified in the 
			EmployerOverride job registry key.

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Richard W Collins		05/15/2008	TD #3001 (BAEDI) and ITG #80144

History:	

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= xx
SET		@intJobsID 			= xxx
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_pb_Farmington]	@intEmployersID, 
											@intJobsID,
											@intLogLoadID,
											@intTestMode,
											@intAuditMode,
											@intTrackChanges
*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)
DECLARE @varStoredProc			varchar(200)
DECLARE @varLogMsg				varchar(200)


/*
	DECLARE	@intEmployersID		int
	DECLARE	@intJobsID			int
	DECLARE	@intLogLoadID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int

	SET 	@intEmployersID		= xx
	SET		@intJobsID 			= xxx
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_pb_Farmington'


/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
SET @varLogMsg = 'Dynamic Mapping'

EXEC sp_br_DynamicMapping	@intEmployersID, 
							@intJobsID, 
							@intLogLoadID, 
							1
							


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
		Additional Mapping (if any)
*************************************************************************/

-- SIDS Mapping
SET @varLogMsg = 'Create #SIDS'

SELECT 	* 
INTO 	#SIDS 
FROM 	pbSelectionItemDocumentSignature
WHERE 	DocumentTypeID = 1
AND		SignatureTypeID = 1
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	
	
	
SET @varLogMsg = 'Update SIDS Data on DO table'

UPDATE	DO
SET		[ExecState] = 	SIDS.[SignatureState],
		[ExecDate]	= 	SIDS.[SignatureDateTime]
FROM	DataOutpbFarmington DO
		INNER JOIN #SIDS SIDS
			ON	DO.[mapJobsID]		=	SIDS.[mapJobsID]
			AND	DO.[EmployerID]		=	SIDS.[EmployerID]
			AND	DO.[PersonID]		= 	SIDS.[PersonID]
			AND	DO.[PeriodID]		=	SIDS.[PeriodID]
			AND	DO.[BenefitID]		=	SIDS.[BenefitID]
			AND	DO.[DependentID]	=	SIDS.[DependentID]
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


	
	

SET @varLogMsg = 'Update Enrollers'

UPDATE	DO
SET		[EnrollerFirstName] = 	UPPER(L.FName),
		[EnrollerInitial]	= 	UPPER(L.MName),
		[EnrollerLastName]	= 	UPPER(L.LName)
FROM	DataOutpbFarmington DO
		INNER JOIN pbLogon L
			ON	DO.[mapJobsID]		=	L.[mapJobsID]
			AND	DO.[AuditLogonID]	= 	L.[LogonID]
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	
	
	
SET @varLogMsg = 'Set Uppercase logic'

UPDATE	DO
SET		[EmployeeLastName]	= 	UPPER(EmployeeLastName),
		[EmployeeFirstName]	= 	UPPER(EmployeeFirstName),
		[EmployeeInitial] 	=	UPPER(EmployeeInitial),
		[EmployeeStreet1] 	=	UPPER(EmployeeStreet1),
		[EmployeeStreet2] 	=	UPPER(EmployeeStreet2),
		[EmployeeCity] 		=	UPPER(EmployeeCity),
		[EmployeeState] 	=	UPPER(EmployeeState)
FROM	DataOutpbFarmington DO
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		



/*************************************************************************
	VB LIFE
*************************************************************************/

SET @varLogMsg = 'Set SelectionItemVWBLife fields'

UPDATE	DO	
SET		[LifeFaceAmt]			= 	SIVL.[FaceAmount],
		[LifeBasePremium]		=	Convert(varchar,UPCPF.[nbrPayPeriods] * SIVL.[PerPayPeriodBasePremium]),
		[LifeADB]				=	CASE 
										WHEN
											DO.[BenefitTypeID] in (16,17) THEN
												CASE WHEN SIVL.[PerPayPeriodADBPremium] > 0 
													THEN 'Y'
													ELSE 'N'
												END
										ELSE 
											NULL
									END,
		[LifeADBPremium]		=	CASE
										WHEN
											DO.[BenefitTypeID] in (16,17) THEN
												'0' + Convert(varchar,(UPCPF.[nbrPayPeriods] * SIVL.[PerPayPeriodADBPremium]))
										ELSE 
											NULL
									END,
		[LifeCTRUnits]			=	SIVL.[CTRUnits],
		[LifeCTRPremium]		=	Convert(varchar,UPCPF.[nbrPayPeriods] * SIVL.[PerPayPeriodCTRPremium]),
		[LIFELTC]				=	CASE 
										WHEN
											SIVL.[PerPayPeriodLTCPremium]=0 THEN 'N'
										WHEN
											SIVL.[PerPayPeriodLTCPremium] IS NULL THEN NULL
										ELSE
											'Y'
									END,
		[LIFELTCPremium]		=	Convert(varchar,UPCPF.[nbrPayPeriods] * SIVL.[PerPayPeriodLTCPremium]),
		[LIFEWaiverOfPremium]	=	CASE 
										WHEN
											SIVL.[PerPayPeriodWaiverPremium]=0 THEN	'N' 
										WHEN
											SIVL.[PerPayPeriodWaiverPremium] IS NULL THEN NULL
										ELSE 'Y'
									END,
		[LifeWPPremium]			=	Convert(varchar,UPCPF.[nbrPayPeriods] * SIVL.[PerPayPeriodWaiverPremium]),
		[Life20YearTerm]		=	CASE 
										WHEN
											SIVL.[PerPayPeriodTerm20Premium]=0 THEN	'N' 
										WHEN
											SIVL.[PerPayPeriodTerm20Premium] IS NULL THEN NULL
										ELSE 'Y'
									END,
		[Life20YearTermPremium]	=	Convert(varchar,SIVL.[PerPayPeriodTerm20Premium]),
		[Life20YearTermWaiverOfPremium] =
									CASE 
										WHEN
											SIVL.[PerPayPeriodWaiverTerm20Premium]=0 THEN	'N' 
										WHEN
											SIVL.[PerPayPeriodWaiverTerm20Premium] IS NULL THEN NULL
										ELSE 'Y'
									END,
		[Life20YearTermWPPremium] =	Convert(varchar,SIVL.[PerPayPeriodWaiverTerm20Premium]),
		[LifeAir]				=	SIVL.[AIR]
FROM	DataOutpbFarmington DO
		INNER JOIN pbPerson P
			ON	DO.[PersonID]		=	P.[PersonID]
		INNER JOIN pbEmployerClass EC
			ON 	EC.[ClassID] 		=	P.[ClassID]
			AND	EC.[EmployerID]	 	= 	P.[EmployerID]
		INNER JOIN pbSelectionItemVWBLife SIVL
			ON 	DO.[mapJobsID] 		= 	SIVL.[mapJobsID]
			AND	DO.[EmployerID]		= 	SIVL.[EmployerID]
			AND	DO.[PersonID]		= 	SIVL.[PersonID]
			AND	DO.[PeriodID]		=	SIVL.[PeriodID]
			AND	DO.[BenefitID]		=	SIVL.[BenefitID]
			AND	DO.[DependentID]	=	SIVL.[DependentID]
		INNER JOIN pbUPCPayFrequency UPCPF
			ON	UPCPF.[PayFrequencyID] = EC.[PayFrequencyID]
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


/*************************************************************************
	VB Term LIFE
*************************************************************************/

SET @varLogMsg = 'Set SelectionItemVWBTermLife fields'

UPDATE	DO	
SET		[TermBaseBenefit]			= 	SIVLT.[BenefitAmount],
		[TermBasePremium]			=	SIVLT.[AnnualBasePremium],
		[TermSpouseRider]			=	CASE 
											WHEN
												SIVLT.[AnnualSTRPremium]=0 THEN	'N' 
											WHEN
												SIVLT.[AnnualSTRPremium] IS NULL THEN NULL
											ELSE 'Y'
										END,
		[TermSpouseRiderBenefit]	=	SIVLT.[AnnualSTRPremium],
		[TermSpouseRiderPremium]	=	SIVLT.[AnnualSTRPremium],
		[TermADB]					=	SIVLT.[ADB],
		[TermADBPremium]			=	SIVLT.[AnnualADBPremium],
		[TermCTR]					=	CASE 
											WHEN
												SIVLT.[AnnualCTRPremium]=0 THEN	'N' 
											WHEN
												SIVLT.[AnnualCTRPremium] IS NULL THEN NULL
											ELSE 'Y'
										END,
		[TermCTRBenefit]			=	SIVLT.[CTRUnits],
		[TermCTRPremium]			=	SIVLT.[AnnualCTRPremium],
		[TermWaiverOfPremium]		=	SIVLT.[WP],
		[TermWPPremium]				=	SIVLT.[AnnualWPPremium],
		[TermLBOR]					=	SIVLT.[LBOR],
		[TermLBORPremium]			=	CASE
											WHEN
												SIVLT.[LBOR] in ('Y','N') THEN 0
											ELSE null
										END
FROM	DataOutpbFarmington DO
		INNER JOIN pbPerson P
			ON	DO.[PersonID]		=	P.[PersonID]
		INNER JOIN pbEmployerClass EC
			ON 	EC.[ClassID] 		=	P.[ClassID]
			AND	EC.[EmployerID]	 	= 	P.[EmployerID]
		INNER JOIN pbSelectionItemVWBTermLife SIVLT
			ON 	DO.[mapJobsID] 		= 	SIVLT.[mapJobsID]
			AND	DO.[EmployerID]		= 	SIVLT.[EmployerID]
			AND	DO.[PersonID]		= 	SIVLT.[PersonID]
			AND	DO.[PeriodID]		=	SIVLT.[PeriodID]
			AND	DO.[BenefitID]		=	SIVLT.[BenefitID]
			AND	DO.[DependentID]	=	SIVLT.[DependentID]
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		



/*************************************************************************
	Critical Illness
*************************************************************************/

SET @varLogMsg = 'Set SelectionItemVWBCI fields'

UPDATE	DO	
SET		[CI_EE_Benefit]				= 	SIVCI.[BenefitAmount],
		[CI_EE_BasePremium]			=	SIVCI.[AnnualBasePremium],
		[CI_EE_CancerPremium]		=	SIVCI.[AnnualCancerPremium], 
		[CI_EE_HS_Premium]			=	SIVCI.[AnnualHSBPremium],
		[CI_EE_ASCI]				=	SIVCI.[ASCI]
FROM	DataOutpbFarmington DO
/*
		INNER JOIN pbPerson P
			ON	DO.[PersonID]		=	P.[PersonID]
		INNER JOIN pbEmployerClass EC
			ON 	EC.[ClassID] 		=	P.[ClassID]
			AND	EC.[EmployerID]	 	= 	P.[EmployerID]
			*/
		INNER JOIN pbSelectionItemVWBCI SIVCI
			ON 	DO.[mapJobsID] 		= 	SIVCI.[mapJobsID]
			AND	DO.[EmployerID]		= 	SIVCI.[EmployerID]
			AND	DO.[PersonID]		= 	SIVCI.[PersonID]
			AND	DO.[PeriodID]		=	SIVCI.[PeriodID]
			AND	DO.[BenefitID]		=	SIVCI.[BenefitID]
			AND	DO.[DependentID]	=	SIVCI.[DependentID]
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


/*************************************************************************
	Group Critical Illness
*************************************************************************/

SET @varLogMsg = 'Set SelectionItemGroupCI fields'

UPDATE	DO	
SET		[GCI_EE_Benefit]				= 	GCI.[CoverageAmount],
		[GCI_EE_Original_Benefit]		=	GCI.[OriginalCoverageAmount],
		[GCI_EE_Base_Premium]			=	GCI.[PremiumBaseAnnual], 
		[GCI_EE_Wellness_Premium]		=	GCI.[PremiumWellnessAnnual],
		[GCI_EE_Cancer_Included]		=	GCI.[CancerProvisionIncluded],
		[GCI_EE_Level_Applied_For]		=	GCI.[LevelAppliedFor],
		[GCI_EE_Cancer_Applied_For] 	=	GCI.[CancerAppliedFor],
		[GCI_EE_Mammography_Premium]	=	GCI.[PremiumMammographyAnnual]
FROM	DataOutpbFarmington DO
		INNER JOIN pbPerson P
			ON	DO.[PersonID]		=	P.[PersonID]
		INNER JOIN pbEmployerClass EC
			ON 	EC.[ClassID] 		=	P.[ClassID]
			AND	EC.[EmployerID]	 	= 	P.[EmployerID]
		INNER JOIN pbSelectionItemGroupCI GCI
			ON 	DO.[mapJobsID] 		= 	GCI.[mapJobsID]
			AND	DO.[EmployerID]		= 	GCI.[EmployerID]
			AND	DO.[PersonID]		= 	GCI.[PersonID]
			AND	DO.[PeriodID]		=	GCI.[PeriodID]
			AND	DO.[BenefitID]		=	GCI.[BenefitID]
			AND	DO.[DependentID]	=	GCI.[DependentID]
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

/*************************************************************************
	STD
*************************************************************************/

SET @varLogMsg = 'Set SelectionItemVWBSTD fields'

UPDATE	DO	
SET		[ProtectorBenefitOnJob]				= 	SIVS.[DIOnJobAmount],
		[ProtectorBenefitSicknessOffJob]	=	SIVS.[DIBenefitAmount],
		[ProtectorElimACC]					=	SIVS.[DIPeriodEPAcc], 
		[ProtectorElimSick]					=	SIVS.[DIPeriodEPSick],
		[ProtectorBenPeriod]				=	SIVS.[DIPeriodBP],
		[ProtectorPremiumOnJob]				=	SIVS.[OnJobAccidentAnnualPremium],
		[ProtectorPremiumSicknessOffJob] 	=	SIVS.[AnnualBasePolicyPremium],
		[ProtectorClass]					=	UPCVSOC.[OccClassDesc],
		[ProtectorIssueType]				=	UPCVSCT.[CoverageTypeDesc],
		[MentalIllnessPremium]				=	SIVS.[MentalHealthRiderAnnualPremium]
FROM	DataOutpbFarmington DO
		INNER JOIN pbPerson P
			ON	DO.[PersonID]				=	P.[PersonID]
		INNER JOIN pbEmployerClass EC
			ON 	EC.[ClassID] 				=	P.[ClassID]
			AND	EC.[EmployerID]	 			= 	P.[EmployerID]
		INNER JOIN pbSelectionItemVWBSTD SIVS
			ON 	DO.[mapJobsID] 				= 	SIVS.[mapJobsID]
			AND	DO.[EmployerID]				= 	SIVS.[EmployerID]
			AND	DO.[PersonID]				= 	SIVS.[PersonID]
			AND	DO.[PeriodID]				=	SIVS.[PeriodID]
			AND	DO.[BenefitID]				=	SIVS.[BenefitID]
			AND	DO.[DependentID]			=	SIVS.[DependentID]
		INNER JOIN pbUPCVWBSTDOccClass UPCVSOC
			ON	UPCVSOC.[OccClassID]		=	SIVS.[OccClassID]
		INNER JOIN pbUPCVWBSTDCoverageType UPCVSCT
			ON	UPCVSCT.[CoverageTypeID]	=	SIVS.[CoverageTypeID]			
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

/*************************************************************************
	Accident
*************************************************************************/

SET @varLogMsg = 'Set SelectionItemVWBAccident fields'

UPDATE	DO	
SET		[AccidentPlan]							= 	SIVA.[PlanTypeID],
		[AccidentCoverageCode]					=	CASE WHEN SIVA.[CoveragePlanID] in (0,1,2,3,4) THEN SIVA.[CoveragePlanID] ELSE NULL END,
		[AccidentBasePremium]					=	CAST(CAST(SIVA.[AnnualBasePolicyPremium] as decimal(18,4)) as varchar), 
		[AccidentPolicyHolder]					=	CASE 
														WHEN 
															UPCRT.[RelationTypeID] IS NULL THEN NULL
														WHEN 
															UPCRT.[RelationTypeID] = 0 THEN 'E'
														WHEN 
															UPCRT.[RelationTypeSpouse] = 1 THEN 'S' 
														ELSE 
															'C'
													END,
		[AccidentDIRider]						=	SIVA.[DIRider],
		[AccidentDI_EE_RiderPremium]			=	CASE
														WHEN
															SIVA.[DependentID] = 0 THEN SIVA.[AnnualDIRiderPremium]
														ELSE
															NULL
													END,
		[AccidentDI_EE_MonthlyBenefit]			=	SIVA.[DIRiderBenefitAmt],

		[AccidentDIEliminationPeriod]			=	CASE
														WHEN 
															(SIVA.[DIRiderEPSick] = -1 AND SIVA.[DIRiderEPAcc] > -1) THEN CAST(SIVA.[DIRiderEPAcc] as varchar)
														WHEN
															(SIVA.[DIRiderEPSick] > -1 AND SIVA.[DIRiderEPAcc] > -1) THEN CAST(SIVA.[DIRiderEPAcc] as varchar) + '/' + CAST(SIVA.[DIRiderEPSick] as varchar) 
														ELSE
															NULL
													END,
		[AccidentDIBenefitPeriod]				=	CASE
														WHEN
															SIVA.[DIRiderBP] > -1 THEN SIVA.[DIRiderBP] 
														ELSE
															NULL
													END,
		[AccidentSicknessHospitalRider]			=	SIVA.[SHCRider],
		[AccidentSicknessHospitalRiderPremium]	=	CAST(CAST(SIVA.[AnnualSHCRiderPremium] as decimal(18,4)) as varchar)
FROM	DataOutpbFarmington DO
		INNER JOIN pbPerson P
			ON	DO.[PersonID]				=	P.[PersonID]
		INNER JOIN pbEmployerClass EC
			ON 	EC.[ClassID] 				=	P.[ClassID]
			AND	EC.[EmployerID]	 			= 	P.[EmployerID]
		INNER JOIN pbSelectionItemVWBAccident SIVA
			ON 	DO.[mapJobsID] 				= 	SIVA.[mapJobsID]
			AND	DO.[EmployerID]				= 	SIVA.[EmployerID]
			AND	DO.[PersonID]				= 	SIVA.[PersonID]
			AND	DO.[PeriodID]				=	SIVA.[PeriodID]
			AND	DO.[BenefitID]				=	SIVA.[BenefitID]
			AND	DO.[DependentID]			=	SIVA.[DependentID]
		INNER JOIN pbUPCRelationType UPCRT
			ON	UPCRT.[RelationTypeID]		=	DO.[RelationTypeID]
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		



/*************************************************************************
	Critical Illness - Spouse records
*************************************************************************/

SET @varLogMsg = 'Set Critical Illness - Spouse records'

UPDATE	DO	
SET		[CI_SP_Benefit]							= 	SIVCI.[BenefitAmount],
		[CI_SP_BasePremium]						=	SIVCI.[AnnualBasePremium],
		[CI_SP_CancerPremium]					=	SIVCI.[AnnualCancerPremium],
		[CI_SP_HS_Premium]						=	SIVCI.[AnnualHSBPremium],
		[CI_SpouseName]							=	upper(pd.[fname] + ' ' + pd.[lname]),
		[CI_SpouseDOB]							=	case when datepart(mm, pd.dateofbirth) < 10 then '0' + cast(datepart(mm, pd.dateofbirth) as varchar) else cast(datepart(mm, pd.dateofbirth) as varchar) end
														+ case when datepart(dd, pd.dateofbirth) < 10 then '0' + cast(datepart(dd, pd.dateofbirth) as varchar) else cast(datepart(dd, pd.dateofbirth) as varchar) end
														+ right(convert(varchar, year(pd.dateofbirth)), 2),
		[CI_SP_ASCI]							=	SIVCI.[ASCI]
FROM	DataOutpbFarmington DO
		INNER JOIN	pbSelectionItem SI
			ON 	DO.[mapJobsID] 		= 	SI.[mapJobsID]
			AND	DO.[EmployerID]		= 	SI.[EmployerID]
			AND	DO.[PersonID]		= 	SI.[PersonID]
			AND	DO.[PeriodID]		=	SI.[PeriodID]
			AND	DO.[BenefitID]		=	SI.[BenefitID]
			AND	DO.[DependentID]	> 	0
		INNER JOIN pbSelectionItemVWBCI SIVCI
			ON 	DO.[mapJobsID] 		= 	SIVCI.[mapJobsID]
			AND	DO.[EmployerID]		= 	SIVCI.[EmployerID]
			AND	DO.[PersonID]		= 	SIVCI.[PersonID]
			AND	DO.[PeriodID]		=	SIVCI.[PeriodID]
			AND	DO.[BenefitID]		=	SIVCI.[BenefitID]
			AND	DO.[DependentID]	=	SIVCI.[DependentID]
		INNER JOIN pbPersonDependent pd
			ON	DO.[EmployerID]		=	pd.[EmployerID]
			AND	DO.[PersonID]		=	pd.[PersonID]
			AND	DO.[DependentID]	=	pd.[DependentID]
		INNER JOIN pbUPCRelationType UPCRT
			ON	UPCRT.[RelationTypeID]		=	DO.[RelationTypeID]			
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

/*************************************************************************
	Group Critical Illness - Spouse records
*************************************************************************/

SET @varLogMsg = 'Set Group Critical Illness - Spouse records'

UPDATE	DO	
SET		[GCI_SP_Benefit]						= 	GCI.[CoverageAmount],
		[GCI_SP_Original_Benefit]				=	GCI.[OriginalCoverageAmount],
		[GCI_SP_Base_Premium]					=	GCI.[PremiumBaseAnnual],
		[GCI_SP_Wellness_Premium]				=	GCI.[PremiumWellnessAnnual],
		[GCI_SP_Cancer_Included]				=	GCI.[CancerProvisionIncluded],
		[GCI_SP_Level_Applied_For]				=	GCI.[LevelAppliedFor],
		[GCI_SP_Cancer_Applied_For]				=	GCI.[CancerAppliedFor],
		[GCI_SP_Mammography_Premium]			=	GCI.[PremiumMammographyAnnual],
		[GCI_Spouse_Name]						=	upper(pd.[fname] + ' ' + pd.[lname]),
		[GCI_Spouse_DOB]						=	case when datepart(mm, pd.dateofbirth) < 10 then '0' + cast(datepart(mm, pd.dateofbirth) as varchar) else cast(datepart(mm, pd.dateofbirth) as varchar) end
														+ case when datepart(dd, pd.dateofbirth) < 10 then '0' + cast(datepart(dd, pd.dateofbirth) as varchar) else cast(datepart(dd, pd.dateofbirth) as varchar) end
														+ right(convert(varchar, year(pd.dateofbirth)), 2)
FROM	DataOutpbFarmington DO
		INNER JOIN	pbSelectionItem SI
			ON 	DO.[mapJobsID] 		= 	SI.[mapJobsID]
			AND	DO.[EmployerID]		= 	SI.[EmployerID]
			AND	DO.[PersonID]		= 	SI.[PersonID]
			AND	DO.[PeriodID]		=	SI.[PeriodID]
			AND	DO.[BenefitID]		=	SI.[BenefitID]
			AND	DO.[DependentID]	> 	0
		INNER JOIN pbSelectionItemGroupCI GCI
			ON 	DO.[mapJobsID] 		= 	GCI.[mapJobsID]
			AND	DO.[EmployerID]		= 	GCI.[EmployerID]
			AND	DO.[PersonID]		= 	GCI.[PersonID]
			AND	DO.[PeriodID]		=	GCI.[PeriodID]
			AND	DO.[BenefitID]		=	GCI.[BenefitID]
			AND	DO.[DependentID]	=	GCI.[DependentID]
		INNER JOIN pbPersonDependent pd
			ON	DO.[EmployerID]		=	pd.[EmployerID]
			AND	DO.[PersonID]		=	pd.[PersonID]
			AND	DO.[DependentID]	=	pd.[DependentID]
		INNER JOIN pbUPCRelationType UPCRT
			ON	UPCRT.[RelationTypeID]		=	DO.[RelationTypeID]			
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


/*************************************************************************
	 Critical Illness - Child records
*************************************************************************/


SET @varLogMsg = 'Set Critical Illness - Child records'

UPDATE	DO	
SET		[CI_CH_Benefit]							= 	SIVCI.[BenefitAmount],
		[CI_CH_BasePremium]						=	SIVCI.[AnnualBasePremium],
		[CI_CH_CancerPremium]					=	SIVCI.[AnnualCancerPremium],
		[CI_CH_HS_Premium]						=	SIVCI.[AnnualHSBPremium],
		[CI_CH_ASCI]							=	SIVCI.[ASCI]
FROM	DataOutpbFarmington DO
		INNER JOIN	pbSelectionItem SI
			ON 	DO.[mapJobsID] 		= 	SI.[mapJobsID]
			AND	DO.[EmployerID]		= 	SI.[EmployerID]
			AND	DO.[PersonID]		= 	SI.[PersonID]
			AND	DO.[PeriodID]		=	SI.[PeriodID]
			AND	DO.[BenefitID]		=	SI.[BenefitID]
			AND	DO.[DependentID]	=	-1000
		INNER JOIN pbSelectionItemVWBCI SIVCI
			ON 	DO.[mapJobsID] 		= 	SIVCI.[mapJobsID]
			AND	DO.[EmployerID]		= 	SIVCI.[EmployerID]
			AND	DO.[PersonID]		= 	SIVCI.[PersonID]
			AND	DO.[PeriodID]		=	SIVCI.[PeriodID]
			AND	DO.[BenefitID]		=	SIVCI.[BenefitID]
			AND	DO.[DependentID]	=	SIVCI.[DependentID]
		INNER JOIN pbPersonDependent pd
			ON	DO.[EmployerID]		=	pd.[EmployerID]
			AND	DO.[PersonID]		=	pd.[PersonID]
			AND	DO.[DependentID]	=	pd.[DependentID]
		INNER JOIN pbUPCRelationType UPCRT
			ON	UPCRT.[RelationTypeID]		=	DO.[RelationTypeID]			
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


/*************************************************************************
	 Life APL
*************************************************************************/

SET @varLogMsg = 'Set Life APL'

UPDATE	DO	
SET		[LifeAPL]						= 	SIA.[Answer]
FROM	DataOutpbFarmington DO
		INNER JOIN	pbSelectionItemAnswer SIA
			ON	DO.[mapJobsID]			=	SIA.[mapJobsID]
			AND	DO.[EmployerID]			=	SIA.[EmployerID]
			AND	DO.[PersonID]			=	SIA.[PersonID]
			AND	DO.[PeriodID]			=	SIA.[PeriodID]
			AND	DO.[BenefitID]			=	SIA.[BenefitID]
			AND	DO.[DependentID]		=	SIA.[DependentID]
		INNER JOIN	pbUPCVWBQuestion Q
			ON 	Q.[QuestionID] 			= 	SIA.[QuestionID]
			AND	Q.[BenefitTypeID]		IN (16,17)
			AND	Q.[QuestionTypeID]		=	1070
		INNER JOIN pbEmployerPeriodBenefit EPB
			ON	EPB.[EmployerID]		=	DO.[EmployerID]
			AND	EPB.[PeriodID]			=	DO.[PeriodID]
			AND	EPB.[BenefitID]			=	DO.[BenefitID]
			AND	EPB.[BenefitTypeID]		IN (16,17)
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

/*************************************************************************
	 Insured Smoker
*************************************************************************/

SET @varLogMsg = 'Set Insured Smoker'

UPDATE	DO	
SET		[InsuredSmoker]					= 	SIA.[Answer]
FROM	DataOutpbFarmington DO
		INNER JOIN	pbSelectionItemAnswer SIA
			ON	DO.[mapJobsID]			=	SIA.[mapJobsID]
			AND	DO.[EmployerID]			=	SIA.[EmployerID]
			AND	DO.[PersonID]			=	SIA.[PersonID]
			AND	DO.[PeriodID]			=	SIA.[PeriodID]
			AND	DO.[BenefitID]			=	SIA.[BenefitID]
			AND	DO.[DependentID]		=	SIA.[DependentID]
		INNER JOIN	pbUPCVWBQuestion Q
			ON 	Q.[QuestionID] 			= 	SIA.[QuestionID]
			AND	Q.[BenefitTypeID]		IN (16,17)
			AND	Q.[QuestionTypeID]		=	1010
		INNER JOIN pbEmployerPeriodBenefit EPB
			ON	EPB.[EmployerID]		=	DO.[EmployerID]
			AND	EPB.[PeriodID]			=	DO.[PeriodID]
			AND	EPB.[BenefitID]			=	DO.[BenefitID]
			AND	EPB.[BenefitTypeID]		IN (16,17)
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

/*************************************************************************
	 Insured Smoker -- Spouse
*************************************************************************/

SET @varLogMsg = 'Set Insured Smoker -- Spouse'

UPDATE	DO	
SET		[InsuredSmoker]					= 	SIA.[Answer]
FROM	DataOutpbFarmington DO
		INNER JOIN	pbSelectionItemAnswer SIA
			ON	DO.[mapJobsID]			=	SIA.[mapJobsID]
			AND	DO.[EmployerID]			=	SIA.[EmployerID]
			AND	DO.[PersonID]			=	SIA.[PersonID]
			AND	DO.[PeriodID]			=	SIA.[PeriodID]
			AND	DO.[BenefitID]			=	SIA.[BenefitID]
			AND	DO.[DependentID]		=	SIA.[DependentID]
			AND	DO.[DependentID]		>	0
		INNER JOIN	pbUPCVWBQuestion Q
			ON 	Q.[QuestionID] 			= 	SIA.[QuestionID]
			AND	Q.[BenefitTypeID]		IN (16,17)
			AND	Q.[QuestionTypeID]		=	1020
		INNER JOIN pbEmployerPeriodBenefit EPB
			ON	EPB.[EmployerID]		=	DO.[EmployerID]
			AND	EPB.[PeriodID]			=	DO.[PeriodID]
			AND	EPB.[BenefitID]			=	DO.[BenefitID]
			AND	EPB.[BenefitTypeID]		IN (16,17)
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


/*************************************************************************
	 Insured Smoker -- Term Life
*************************************************************************/

SET @varLogMsg = 'Set  Insured Smoker -- Term Life'

UPDATE	DO	
SET		[InsuredSmoker]					= 	SIA.[Answer]
FROM	DataOutpbFarmington DO
		INNER JOIN	pbSelectionItemAnswer SIA
			ON	DO.[mapJobsID]			=	SIA.[mapJobsID]
			AND	DO.[EmployerID]			=	SIA.[EmployerID]
			AND	DO.[PersonID]			=	SIA.[PersonID]
			AND	DO.[PeriodID]			=	SIA.[PeriodID]
			AND	DO.[BenefitID]			=	SIA.[BenefitID]
			AND	DO.[DependentID]		=	SIA.[DependentID]
		INNER JOIN	pbUPCVWBQuestion Q
			ON 	Q.[QuestionID] 			= 	SIA.[QuestionID]
			AND	Q.[BenefitTypeID]		=	22
			AND	Q.[QuestionTypeID]		=	2
		INNER JOIN pbEmployerPeriodBenefit EPB
			ON	EPB.[EmployerID]		=	DO.[EmployerID]
			AND	EPB.[PeriodID]			=	DO.[PeriodID]
			AND	EPB.[BenefitID]			=	DO.[BenefitID]
			AND	EPB.[BenefitTypeID]		=	22
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		



/*************************************************************************
	 Insured Smoker -- CI
*************************************************************************/

SET @varLogMsg = 'Set  Insured Smoker -- CI'

UPDATE	DO	
SET		[InsuredSmoker]					= 	SIA.[Answer]
FROM	DataOutpbFarmington DO
		INNER JOIN	pbSelectionItemAnswer SIA
			ON	DO.[mapJobsID]			=	SIA.[mapJobsID]
			AND	DO.[EmployerID]			=	SIA.[EmployerID]
			AND	DO.[PersonID]			=	SIA.[PersonID]
			AND	DO.[PeriodID]			=	SIA.[PeriodID]
			AND	DO.[BenefitID]			=	SIA.[BenefitID]
			AND	DO.[DependentID]		=	SIA.[DependentID]
		INNER JOIN	pbUPCVWBQuestion Q
			ON 	Q.[QuestionID] 			= 	SIA.[QuestionID]
			AND	Q.[BenefitTypeID]		=	20
			AND	Q.[QuestionTypeID]		=	30
		INNER JOIN pbEmployerPeriodBenefit EPB
			ON	EPB.[EmployerID]		=	DO.[EmployerID]
			AND	EPB.[PeriodID]			=	DO.[PeriodID]
			AND	EPB.[BenefitID]			=	DO.[BenefitID]
			AND	EPB.[BenefitTypeID]		=	20
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


/*************************************************************************
	 Insured Smoker -- GCI
*************************************************************************/

SET @varLogMsg = 'Set  Insured Smoker -- GCI'

UPDATE	DO	
SET		[InsuredSmoker]					= 	SIA.[Answer]
FROM	DataOutpbFarmington DO
		INNER JOIN	pbSelectionItemAnswer SIA
			ON	DO.[mapJobsID]			=	SIA.[mapJobsID]
			AND	DO.[EmployerID]			=	SIA.[EmployerID]
			AND	DO.[PersonID]			=	SIA.[PersonID]
			AND	DO.[PeriodID]			=	SIA.[PeriodID]
			AND	DO.[BenefitID]			=	SIA.[BenefitID]
			AND	DO.[DependentID]		=	SIA.[DependentID]
		INNER JOIN	pbUPCVWBQuestion Q
			ON 	Q.[QuestionID] 			= 	SIA.[QuestionID]
			AND	Q.[BenefitTypeID]		=	36
			AND	Q.[QuestionTypeID]		=	8
		INNER JOIN pbEmployerPeriodBenefit EPB
			ON	EPB.[EmployerID]		=	DO.[EmployerID]
			AND	EPB.[PeriodID]			=	DO.[PeriodID]
			AND	EPB.[BenefitID]			=	DO.[BenefitID]
			AND	EPB.[BenefitTypeID]		=	36
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


/*************************************************************************
	 Insured Smoker -- CI Spouse
*************************************************************************/

SET @varLogMsg = 'Set  Insured Smoker -- CI Spouse'

UPDATE	DO	
SET		[InsuredSmoker]					= 	SIA.[Answer]
FROM	DataOutpbFarmington DO
		INNER JOIN	pbSelectionItemAnswer SIA
			ON	DO.[mapJobsID]			=	SIA.[mapJobsID]
			AND	DO.[EmployerID]			=	SIA.[EmployerID]
			AND	DO.[PersonID]			=	SIA.[PersonID]
			AND	DO.[PeriodID]			=	SIA.[PeriodID]
			AND	DO.[BenefitID]			=	SIA.[BenefitID]
			AND	DO.[DependentID]		=	SIA.[DependentID]
			AND	DO.[DependentID]		>	0
		INNER JOIN	pbUPCVWBQuestion Q
			ON 	Q.[QuestionID] 			= 	SIA.[QuestionID]
			AND	Q.[BenefitTypeID]		=	20
			AND	Q.[QuestionTypeID]		=	30
		INNER JOIN pbEmployerPeriodBenefit EPB
			ON	EPB.[EmployerID]		=	DO.[EmployerID]
			AND	EPB.[PeriodID]			=	DO.[PeriodID]
			AND	EPB.[BenefitID]			=	DO.[BenefitID]
			AND	EPB.[BenefitTypeID]		=	20
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


/*************************************************************************
	 Insured Smoker -- GCI
*************************************************************************/

SET @varLogMsg = 'Set  Insured Smoker -- GCI Spouse'

UPDATE	DO	
SET		[InsuredSmoker]					= 	SIA.[Answer]
FROM	DataOutpbFarmington DO
		INNER JOIN	pbSelectionItemAnswer SIA
			ON	DO.[mapJobsID]			=	SIA.[mapJobsID]
			AND	DO.[EmployerID]			=	SIA.[EmployerID]
			AND	DO.[PersonID]			=	SIA.[PersonID]
			AND	DO.[PeriodID]			=	SIA.[PeriodID]
			AND	DO.[BenefitID]			=	SIA.[BenefitID]
			AND	DO.[DependentID]		=	SIA.[DependentID]
			AND	DO.[DependentID]		>	0
		INNER JOIN	pbUPCVWBQuestion Q
			ON 	Q.[QuestionID] 			= 	SIA.[QuestionID]
			AND	Q.[BenefitTypeID]		=	36
			AND	Q.[QuestionTypeID]		=	8
		INNER JOIN pbEmployerPeriodBenefit EPB
			ON	EPB.[EmployerID]		=	DO.[EmployerID]
			AND	EPB.[PeriodID]			=	DO.[PeriodID]
			AND	EPB.[BenefitID]			=	DO.[BenefitID]
			AND	EPB.[BenefitTypeID]		=	36
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

/*************************************************************************
	 Logon and Authentication Types
*************************************************************************/

SET @varLogMsg = 'Set Logon and Authentication Types'

UPDATE	DO	
SET		[LogonType]								=	UPCLType.[LogonTypeDesc],
		[AuthenticationType]					=	UPCAType.[AuthenticationTypeDesc]
FROM	DataOutpbFarmington DO
		INNER JOIN #SIDS SIDS
			ON	DO.[mapJobsID]					=	SIDS.[mapJobsID]
			AND	DO.[EmployerID]					=	SIDS.[EmployerID]
			AND	DO.[PersonID]					= 	SIDS.[PersonID]
			AND	DO.[PeriodID]					=	SIDS.[PeriodID]
			AND	DO.[BenefitID]					=	SIDS.[BenefitID]
			AND	DO.[DependentID]				=	SIDS.[DependentID]
		INNER JOIN pbUPCLogonType UPCLType
			ON 	UPCLType.[LogonTypeID]			=	SIDS.[LogonTypeID]
		INNER JOIN pbUPCAuthenticationType UPCAType
			ON	UPCAType.[AuthenticationTypeID]	=	SIDS.[AuthenticationTypeID]
WHERE	DO.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


/*************************************************************************
CONVERSION
*************************************************************************/
SET @varLogMsg = 'Conversions'

EXEC sp_Conversion_ForJobTables	@intEmployersID, 
								@intJobsID
								
	

							
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg



/*************************************************************************
BUSINESS RULE
*************************************************************************/

SET @varLogMsg = 'Business Rules'

EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutpbFarmington', 'EmployeeSSN', '-', '', 0
EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutpbFarmington', 'InsuredSSN', '-', '', 0

EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutpbFarmingtonBen', 'EmployeeSSN', '-', '', 0
EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutpbFarmingtonBenInstr', 'EmployeeSSN', '-', '', 0

EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutpbFarmington', 'EmployeeHomePhone', '-', '', 0
EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutpbFarmington', 'EmployeeHomePhone', ')', '', 0
EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutpbFarmington', 'EmployeeHomePhone', '(', '', 0

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutpbFarmington', 'EmployeeDateOfBirth',997,0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutpbFarmington', 'EmployeeDateOfHire',997,0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutpbFarmington', 'UpdateDate',997,0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutpbFarmington', 'ExecDate',997,0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutpbFarmington', 'InsuredDOB',997,0


/*************************************************************************
	Custom formatting to match Query Tool Output
*************************************************************************/
UPDATE	DO
SET		AccidentDI_EE_RiderPremium = '0'
FROM	DataOutpbFarmington DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		AccidentDI_EE_RiderPremium = '0.00'


UPDATE	DO
SET		AccidentDI_EE_MonthlyBenefit = '0'
FROM	DataOutpbFarmington DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		AccidentDI_EE_MonthlyBenefit = '0.00'




IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
IF @intTrackChanges = 1 
	BEGIN
		/*********************************************
				Flag the New Records with a N
		*********************************************/
		SET @varLogMsg = 'sp_Change_Mark_New_Records'
		
		EXEC sp_Change_Mark_New_Records		@intEmployersID, 
											@intJobsID, 
											@vcAdditionalClause	= '',
											@intAddBackTerm		= 0,
											@intAddBackChange	= 0



											
		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1

		/**********************************************************************************************	
				Set Coverage End Date for termed records
		**********************************************************************************************/
		/*
		DECLARE	@varValue	varchar(255)
		SET		@varValue = CAST(GETDATE() as varchar)
		
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutActivisionC09ADPFSAED',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'HealthCareIneligibleDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '19',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 999

		*/
		/**********************************************************************************************	
				Update Demographic Information from Campus for Records added back
				from the Archive data table.
		**********************************************************************************************/
		
		/*
		
		
		UPDATE	DO
		SET		[LastName] = P.[LastName],
				[FirstName] = P.[FirstName]
				.
				.
				.
		FROM	DataOutXXX DO
				INNER JOIN Persons P
					ON P.[mapJobsID] = DO.[mapJobsID]
					ON P.[PersonsID] = DO.[PersonsID]
		WHERE	DO.[mapJobsID] = @intJobsID
		
		
		
		*/
		
		
		/**********************************************************************************************	
				Do not send term
		**********************************************************************************************/
			
		/*
		EXEC sp_br_DoNotSendTerm	@intJobsID,
									@vcTableName	= 'DataOUTxxx',
									@vcColumnName	= 'Fieldxxx',
									@intTimeOrDays	= 0
		*/
		
		IF @@ERROR != 0 
		BEGIN
			SET		@intError = 10
			GOTO 	ERRORHANDLER
		END
		
		SET @varLogMsg = 'Track Changes Logic'

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1

	END
	
	
DROP TABLE #SIDS

/*************************************************************************
	Date Formatting for Terms added back (if needed)
*************************************************************************/
--EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionC09ADPFSAED', 'DependentCareEligDate',				999, 	0

/*
SET @varLogMsg = 'Term add-back Formatting'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Term add-back Formatting'
*/

/*************************************************************************
	 HEADER / TRAILER
*************************************************************************/
/*
SET @varLogMsg = 'HEADER / TRAILER'	



IF @@ERROR != 0 
			BEGIN
				SET		@intError = 10
				GOTO 	ERRORHANDLER
		END
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

*/


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 10 THEN 'Error at ' + @varLogMsg
			ELSE 'General Error at #' + Cast(@intError as varchar)
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	
	/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'Error', @varMessage, 0 ,0
	
	
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
