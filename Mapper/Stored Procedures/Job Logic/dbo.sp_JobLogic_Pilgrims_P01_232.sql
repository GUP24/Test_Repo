Create Procedure stage.sp_JobLogic_Pilgrims_P01_232 (
		@intClientID		as int,
		@intJobID			as int,
		@intSystemID		as int,
		@intJobRunLogID		as int,
		@intTestMode		as int,
		@intAuditMode		as int,
		@intTrackChanges	as int)

As

/******************************************************************
Purpose :

Returns :   None

Authors :	Sean Macklin 22-Nov-2013

History:	QC# 186494 - Initial

			lsh 2/8/16 - QC 205044 - Replaced code to determine Intake Incident Type 

Notes:

*******************************************************************/
Begin
	Declare @intError		Int
	Declare @varMessage		VarChar(255)
	Declare @varSPName		VarChar(50)
	Declare @varStoredProc	VarChar(200)
	Declare @varLogMsg		VarChar(500)
	Declare @vcRegValue		VarChar(255)

	/*
		DECLARE @intClientID  int = 20001
		DECLARE @intJobID   int = 3213
		DECLARE @intJobRunLogID  int = -1
		DECLARE @intTestMode  int = 1
		DECLARE @intAuditMode  int = 0
		DECLARE @intTrackChanges int = 0
		DECLARE @intSystemID int = 0
		
		EXEC sp_JobLogic_Pilgrims_P01 @intClientID, @intJobID, @intSystemID, @intJobRunLogID, @intTestMode, @intAuditMode, @intTrackChanges
	*/
	Begin Try

		 SET  @varSPName = object_name(@@procid)   

		/*************************************************************************
		 Detail Record Mapping - 1
		*************************************************************************/
		Set @varLogMsg = 'Detail Record Mapping - 1'

		Insert Into DataIOGenericBAS_232 (
			mapJobID,
			mapJobRunLogID,
			mapDirectionFlag,
			mapSystemID,
			mapClientID,
			mapRecordType,
			mapActionCode,
			mapErrorCode,
			KeyField1,
			KeyField2,
			KeyField3,
			Field1,
			Field2,
			Field3,
			Field4,
			Field5,
			Field6,
			Field7,
			Field8,
			Field9,
			Field10,
			Field11,
			Field12,
			Field13,
			Field14,
			Field15,
			Field16,
			Field17,
			Field18,
			Field19,
			Field20,
			Field21,
			Field22,
			Field23)
		 Select Distinct
			@intJobID,																		-- mapJobID
			@intJobRunLogID,																-- mapJobRunLogID
			0,																				-- mapDirectionFlag
			@intSystemID,																	-- mapSystemID
			@intClientID,																	-- mapClientID
			'D',																			-- mapRecordType
			Null,																			-- mapActionCode
			Null,																			-- mapErrorCode
			C.ClaimID,																		-- KeyField1
			C.ClaimID,																		-- KeyField2
			C.ClaimID,																		-- KeyField3
			RTrim(ICI.EmployeeID),															-- EE id
			RTrim(ME.NameLast) + ', ' + RTrim(ME.NameFirst),								-- Name
			IP.EligibilityGroupLabelCode,													-- PEG #
			PD.DivisionID,																	-- Division #
			Replace (PD.DivisionName,'''',''),												-- Division Name
			C.ClaimId,																		-- Incident#
			M.OCICurrentStatus,																-- Claim Status
			M.SIStatusReason,																-- Status Reason
			Null,																			-- Benefit Start Date
			Convert(VarChar(10), CLI.DisabilityCertifyEndDate, 101),						-- Approved Through
			RTrim (CCS.NameLast) + ', ' + RTrim (CCS.NameFirst),							-- STD Claim Manager
			Convert (VarChar , CLI.LastWorkDate, 101),										-- Last Day Worked
			Convert(VarChar(10), ICI.EmployeeHireDate, 101),								-- Date of Hire
			Case CLI.OccupationRelatedCode
				When 'Y' Then 'Y'
				Else ''
			End,																			-- Workers' Comp
			/* lsh 2/8/16 - QC 205044 - Replaced code to determine Intake Incident Type */																	
			case
				when CD.PrimaryDiagnosisCode in ('650','646.90','646.9','669.70','669.7','669.71','O80','O26.9','O82')	
					or CD.SecondaryDiagnosisCode  in ('650','646.90','646.9','669.70','669.7','669.71','O80','O26.9','O82')	
						then 'MAT'
				else
					CLI.DisabilityEventCode
			end,																			-- Intake Incident type
			--Case 
			--	When CLI.PrimaryDiagnosisCode = '' Then ''
			--	When CLI.PrimaryDiagnosisCode >= '630'
			--	And	CLI.PrimaryDiagnosisCode <= '676.999' then 	'MAT'
			--	When CLI.PrimaryDiagnosisCode >= '800'
			--	And	CLI.PrimaryDiagnosisCode <= '999.999' then 	'INJ'
			--	Else 'ILL'
			--End,																			-- Intake Incident Type
			Convert(VarChar(10), CLI.ActualMaternityDeliveryDate, 101),						-- Maternity Delivery Date
			Convert(VarChar(10), CLI.FirstHospitalizationBeginDate, 101),					-- 1st Hospital Date
			Null,																			-- Non-Payable Period Begin
			Null,																			-- Non-Payable Period End
			Case When M.BASReasonCode = 'Recur' Then 'Y' End,								-- Recurrent Flag
			Null,																			-- New or Change identifier
			IA.PolicyId,																	-- Policy ID (For file creator)
			Convert(VarChar(10), CLI.DisabilityBeginDate, 101)								-- Disability Date
		From DataIOClaim_232 C
		Inner Join DataIOIndividualAgreement_232 IA
			On C.ClaimID = IA.ClaimID
			And C.mapJobID = IA.mapJobID
		Inner Join DataIOIndividualPlan_232 IP
			On IP.ClaimID = C.ClaimID  
			And IP.mapJobID = C.mapJobID
		Inner Join DataIOMember_232 ME
			On C.MemberID = ME.MemberID
			And C.mapJobID = ME.mapJobID
		Inner Join DataIOClaimantInfo_232 CLI
			On C.ClaimID = CLI.ClaimID
			And C.mapJobID = CLI.mapJobID
		Inner Join DataIOInsuredClaimInfo_232 ICI
			On C.ClaimID = ICI.ClaimID
			And C.mapJobID = ICI.mapJobID
		Inner Join DataIOClaimStatus_232 CS
			On C.ClaimID = CS.ClaimID
			And C.mapJobID = CS.mapJobID
			And CS.BeginRowDate =(Select Max (BeginRowDate) From DataIOClaimStatus_232 Where ClaimId=CS.ClaimID And mapJobId = CS.mapJobID)
		Inner Join carOCIBASClaimStatusMapping M
			On M.BASEventCode = CS.ClaimStatusEventCode
			And M.BASTypeCode = CS.ClaimStatusTypeCode
			And M.BASReasonCode = CS.ClaimStatusReasonCode
		Inner Join DataIOPolicyDivisiOn_232	PD 
			On	IA.PolicyID  = PD.PolicyID 
			And IA.DivisionID = PD.DivisionID 
			And C.mapJobID = PD.mapJobID 
		inner join DataIOClaimDiagnosis_232 CD
			on c.ClaimID = CD.SourceClaimID
				and c.mapJobID = CD.mapJobID
		Left Join DataIOMember_232 CCS
			On C.UserID = CCS.LoginUserName
			And C.mapJobID = CCS.mapJobID
		Where C.mapJobID = @intJobID
			And CLI.DisabilityCertifyEndDate Is Not Null
			
		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		 Detail Record Mapping - 2 - Non Payable period begin and end dates
		*************************************************************************/
		Set @varLogMsg = 'Detail Record Mapping - 2 - Non Payable period begin and end dates'

		Update D
		Set	Field18 = Convert (VarChar(20), CPD.BeginDate, 101),
			Field19 = Convert (VarChar(20), CPD.EndDate, 101)
		From DataIOGenericBAS_232 D
		Inner Join
			(
				Select ClaimID, BeginDate, EndDate, ROW_NUMBER() OVER (PARTITION BY ClaimID ORDER BY BeginDate DESC, EndDate DESC) as rn
				From DataIOClaimPaymentDetail_232
				Where	mapJobID = @intJobID
					And ComponentCode = 'NPP'
			) CPD
			On D.KeyField1 = CPD.ClaimID
		Where D.mapJobID = @intJobID
			And CPD.rn = 1
			
		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Detail Record Mapping - 3 - Benefit begin date
		*************************************************************************/

		Set @varLogMsg = 'Detail Record Mapping - 4 - Benefit begin date'

		Update D
			Set Field9 = Convert (VarChar, DateAdd(d, 1, IsNull (STD.UserEliminationPeriodEndDate,STD.PlanEliminationPeriodEndDate)), 101)
		From DataIOGenericBAS_232 D
		Inner Join DataIOSTDClaimCoverage_232 STD
			On	D.KeyField1 = STD.ClaimID
			And	D.mapJobID = STD.mapJobID
		Where D.mapJobID = @intJobID
      
		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	End Try

	Begin Catch
		--Get the SP Name
		Select @varSPName = OBJECT_NAME(@@PROCID)

		--This will Raise the Error with the SP Name :: Error Message Set Above
		SET @varMessage = @varSPName + ' :: ' + ERROR_MESSAGE()

		/*************************************************************************
		 Log Error and Conclude Job Logging to mapDataProcessorMonitor
		*************************************************************************/
		EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0

		RAISERROR(@varMessage, 16, 1)
	End Catch

End
Go

Exec dba.StageToDbo
Go