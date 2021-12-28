Create Procedure stage.sp_DataIO_SSIS_Delete_NL_Tables
	(
		@intJobID int,
		@intJobRunLogID int
	)


As Begin

	/******************************************************************
	Purpose : This Proc will Delete all NL Tables in Mapper for the given JobID
	This is called from SSIS Package NLLeaveLoader


	Tables:	NLEmployment
			NLEmploymentPeriod
			NLLeaveEvent
			NLLeavePeriod
			NLClaim
			NLLeavePeriodProtection
			NLLeaveProtectionEligEnvelope
			NLEligEnvelopeRptLine
			NLCoverageClaimXRef
			NLClaimDisability

	Inputs : mapJobID

	Returns : None

	Authors : Richard W Collins 9/08/2014
				QC #189937 - Initial Version

	History:

	Notes:

	*******************************************************************/

	Declare @intError int
	Declare @varMessage varchar(2000)
	Declare @varSPName varchar(100)
	Declare @varLogMsg varchar(255)
	Declare @RowCount Int

	Set @varSPName = OBJECT_NAME(@@PROCID)

	Begin Try

		/******************************************************************
		Delete NLEmployment
		*******************************************************************/
		Set @varLogMsg = 'Delete NLEmployment'
		Set @RowCount = 0

		If Exists (Select * From NLEmployment Where mapJobID = @intJobID And mapJobRunDate = Cast (Convert (VarChar(10),GetDate(),110 ) As DateTime)) Begin

			Delete Tab
			From	NLEmployment Tab
			Where	mapJobID = @intJobID
				And	mapJobRunDate = Cast (Convert (VarChar(10),GetDate(),110 ) As DateTime)

			Set @RowCount = @@RowCount

		End

		Set @VarLogMsg = @varLogMsg + ' - ' + Convert (VarChar,@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Delete NLEmploymentPeriod
		*******************************************************************/
		Set @varLogMsg = 'Delete NLEmploymentPeriod'
		Set @RowCount = 0

		If Exists (Select * From NLEmploymentPeriod Where mapJobID = @intJobID And mapJobRunDate = Cast (Convert (VarChar(10),GetDate(),110 ) As DateTime)) Begin

			Delete Tab
			From	NLEmploymentPeriod Tab
			Where	mapJobID = @intJobID
				And	mapJobRunDate = Cast (Convert (VarChar(10),GetDate(),110 ) As DateTime)

			Set @RowCount = @@RowCount

		End

		Set @VarLogMsg = @varLogMsg + ' - ' + Convert (VarChar,@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Delete NLLeaveEvent
		*******************************************************************/
		Set @varLogMsg = 'Delete NLLeaveEvent'
		Set @RowCount = 0

		If Exists (Select * From NLLeaveEvent Where mapJobID = @intJobID And mapJobRunDate = Cast (Convert (VarChar(10),GetDate(),110 ) As DateTime)) Begin

			Delete Tab
			From	NLLeaveEvent Tab
			Where	mapJobID = @intJobID
				And	mapJobRunDate = Cast (Convert (VarChar(10),GetDate(),110 ) As DateTime)

			Set @RowCount = @@RowCount

		End

		Set @VarLogMsg = @varLogMsg + ' - ' + Convert (VarChar,@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Delete NLLeavePeriod
		*******************************************************************/
		Set @varLogMsg = 'Delete NLLeavePeriod'
		Set @RowCount = 0

		If Exists (Select * From NLLeavePeriod Where mapJobID = @intJobID And mapJobRunDate = Cast (Convert (VarChar(10),GetDate(),110 ) As DateTime)) Begin

			Delete Tab
			From	NLLeavePeriod Tab
			Where	mapJobID = @intJobID
				And	mapJobRunDate = Cast (Convert (VarChar(10),GetDate(),110 ) As DateTime)

			Set @RowCount = @@RowCount

		End

		Set @VarLogMsg = @varLogMsg + ' - ' + Convert (VarChar,@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Delete NLClaim
		*******************************************************************/
		Set @varLogMsg = 'Delete NLClaim'
		Set @RowCount = 0

		If Exists (Select * From NLClaim Where mapJobID = @intJobID And mapJobRunDate = Cast (Convert (VarChar(10),GetDate(),110 ) As DateTime)) Begin

			Delete Tab
			From	NLClaim Tab
			Where	mapJobID = @intJobID
				And	mapJobRunDate = Cast (Convert (VarChar(10),GetDate(),110 ) As DateTime)

			Set @RowCount = @@RowCount

		End

		Set @VarLogMsg = @varLogMsg + ' - ' + Convert (VarChar,@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Delete NLLeavePeriodProtection
		*******************************************************************/
		Set @varLogMsg = 'Delete NLLeavePeriodProtection'
		Set @RowCount = 0

		If Exists (Select * From NLLeavePeriodProtection Where mapJobID = @intJobID And mapJobRunDate = Cast (Convert (VarChar(10),GetDate(),110 ) As DateTime)) Begin

			Delete Tab
			From	NLLeavePeriodProtection Tab
			Where	mapJobID = @intJobID
				And	mapJobRunDate = Cast (Convert (VarChar(10),GetDate(),110 ) As DateTime)

			Set @RowCount = @@RowCount

		End

		Set @VarLogMsg = @varLogMsg + ' - ' + Convert (VarChar,@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Delete NLLeaveProtectionEligEnvelope
		*******************************************************************/
		Set @varLogMsg = 'Delete NLLeaveProtectionEligEnvelope'
		Set @RowCount = 0

		If Exists (Select * From NLLeaveProtectionEligEnvelope Where mapJobID = @intJobID And mapJobRunDate = Cast (Convert (VarChar(10),GetDate(),110 ) As DateTime)) Begin

			Delete Tab
			From	NLLeaveProtectionEligEnvelope Tab
			Where	mapJobID = @intJobID
				And	mapJobRunDate = Cast (Convert (VarChar(10),GetDate(),110 ) As DateTime)

			Set @RowCount = @@RowCount

		End

		Set @VarLogMsg = @varLogMsg + ' - ' + Convert (VarChar,@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Delete NLEligEnvelopeRptLine
		*******************************************************************/
		Set @varLogMsg = 'Delete NLEligEnvelopeRptLine'
		Set @RowCount = 0

		If Exists (Select * From NLEligEnvelopeRptLine Where mapJobID = @intJobID And mapJobRunDate = Cast (Convert (VarChar(10),GetDate(),110 ) As DateTime)) Begin

			Delete Tab
			From	NLEligEnvelopeRptLine Tab
			Where	mapJobID = @intJobID
				And	mapJobRunDate = Cast (Convert (VarChar(10),GetDate(),110 ) As DateTime)

			Set @RowCount = @@RowCount

		End

		Set @VarLogMsg = @varLogMsg + ' - ' + Convert (VarChar,@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Delete NLCoverageClaimXRef
		*******************************************************************/
		Set @varLogMsg = 'Delete NLCoverageClaimXRef'
		Set @RowCount = 0

		If Exists (Select * From NLCoverageClaimXRef Where mapJobID = @intJobID And mapJobRunDate = Cast (Convert (VarChar(10),GetDate(),110 ) As DateTime)) Begin

			Delete Tab
			From	NLCoverageClaimXRef Tab
			Where	mapJobID = @intJobID
				And	mapJobRunDate = Cast (Convert (VarChar(10),GetDate(),110 ) As DateTime)

			Set @RowCount = @@RowCount

		End

		Set @VarLogMsg = @varLogMsg + ' - ' + Convert (VarChar,@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Delete NLClaimDisability
		*******************************************************************/
		Set @varLogMsg = 'Delete NLClaimDisability'
		Set @RowCount = 0

		If Exists (Select * From NLClaimDisability Where mapJobID = @intJobID And mapJobRunDate = Cast (Convert (VarChar(10),GetDate(),110 ) As DateTime)) Begin

			Delete Tab
			From	NLClaimDisability Tab
			Where	mapJobID = @intJobID
				And	mapJobRunDate = Cast (Convert (VarChar(10),GetDate(),110 ) As DateTime)

			Set @RowCount = @@RowCount

		End

		Set @VarLogMsg = @varLogMsg + ' - ' + Convert (VarChar,@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Delete NLLeavePeriodClass
		*******************************************************************/
		Set @varLogMsg = 'Delete NLLeavePeriodClass'
		Set @RowCount = 0

		If Exists (Select * From NLLeavePeriodClass Where mapJobID = @intJobID And mapJobRunDate = Cast (Convert (VarChar(10),GetDate(),110 ) As DateTime)) Begin

			Delete Tab
			From	NLLeavePeriodClass Tab
			Where	mapJobID = @intJobID
				And	mapJobRunDate = Cast (Convert (VarChar(10),GetDate(),110 ) As DateTime)

			Set @RowCount = @@RowCount

		End

		Set @VarLogMsg = @varLogMsg + ' - ' + Convert (VarChar,@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Delete NLEmployeeWorkWeekSchedule
		*******************************************************************/
		Set @varLogMsg = 'Delete NLEmployeeWorkWeekSchedule'
		Set @RowCount = 0

		If Exists (Select * From NLEmployeeWorkWeekSchedule Where mapJobID = @intJobID And mapJobRunDate = Cast (Convert (VarChar(10),GetDate(),110 ) As DateTime)) Begin

			Delete Tab
			From	NLEmployeeWorkWeekSchedule Tab
			Where	mapJobID = @intJobID
				And	mapJobRunDate = Cast (Convert (VarChar(10),GetDate(),110 ) As DateTime)

			Set @RowCount = @@RowCount

		End

		Set @VarLogMsg = @varLogMsg + ' - ' + Convert (VarChar,@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Delete NLEmployeeWorkDaySchedule
		*******************************************************************/
		Set @varLogMsg = 'Delete NLEmployeeWorkDaySchedule'
		Set @RowCount = 0

		If Exists (Select * From NLEmployeeWorkDaySchedule Where mapJobID = @intJobID And mapJobRunDate = Cast (Convert (VarChar(10),GetDate(),110 ) As DateTime)) Begin

			Delete Tab
			From	NLEmployeeWorkDaySchedule Tab
			Where	mapJobID = @intJobID
				And	mapJobRunDate = Cast (Convert (VarChar(10),GetDate(),110 ) As DateTime)

			Set @RowCount = @@RowCount

		End

		Set @VarLogMsg = @varLogMsg + ' - ' + Convert (VarChar,@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Delete NLParty
		*******************************************************************/
		Set @varLogMsg = 'Delete NLParty'
		Set @RowCount = 0

		If Exists (Select * From NLParty Where mapJobID = @intJobID And mapJobRunDate = Cast (Convert (VarChar(10),GetDate(),110 ) As DateTime)) Begin

			Delete Tab
			From	NLParty Tab
			Where	mapJobID = @intJobID
				And	mapJobRunDate = Cast (Convert (VarChar(10),GetDate(),110 ) As DateTime)

			Set @RowCount = @@RowCount

		End

		Set @VarLogMsg = @varLogMsg + ' - ' + Convert (VarChar,@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Delete NLPartyIndividualName
		*******************************************************************/
		Set @varLogMsg = 'Delete NLPartyIndividualName'
		Set @RowCount = 0

		If Exists (Select * From NLPartyIndividualName Where mapJobID = @intJobID And mapJobRunDate = Cast (Convert (VarChar(10),GetDate(),110 ) As DateTime)) Begin

			Delete Tab
			From	NLPartyIndividualName Tab
			Where	mapJobID = @intJobID
				And	mapJobRunDate = Cast (Convert (VarChar(10),GetDate(),110 ) As DateTime)

			Set @RowCount = @@RowCount

		End

		Set @VarLogMsg = @varLogMsg + ' - ' + Convert (VarChar,@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Delete NLPartyIndividual
		*******************************************************************/
		Set @varLogMsg = 'Delete NLPartyIndividual'
		Set @RowCount = 0

		If Exists (Select * From NLPartyIndividual Where mapJobID = @intJobID And mapJobRunDate = Cast (Convert (VarChar(10),GetDate(),110 ) As DateTime)) Begin

			Delete Tab
			From	NLPartyIndividual Tab
			Where	mapJobID = @intJobID
				And	mapJobRunDate = Cast (Convert (VarChar(10),GetDate(),110 ) As DateTime)

			Set @RowCount = @@RowCount

		End

		Set @VarLogMsg = @varLogMsg + ' - ' + Convert (VarChar,@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Delete NLPartyAddress
		*******************************************************************/
		Set @varLogMsg = 'Delete NLPartyAddress'
		Set @RowCount = 0

		If Exists (Select * From NLPartyAddress Where mapJobID = @intJobID And mapJobRunDate = Cast (Convert (VarChar(10),GetDate(),110 ) As DateTime)) Begin

			Delete Tab
			From	NLPartyAddress Tab
			Where	mapJobID = @intJobID
				And	mapJobRunDate = Cast (Convert (VarChar(10),GetDate(),110 ) As DateTime)

			Set @RowCount = @@RowCount

		End

		Set @VarLogMsg = @varLogMsg + ' - ' + Convert (VarChar,@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Delete NLPartyID
		*******************************************************************/
		Set @varLogMsg = 'Delete NLPartyID'
		Set @RowCount = 0

		If Exists (Select * From NLPartyID Where mapJobID = @intJobID And mapJobRunDate = Cast (Convert (VarChar(10),GetDate(),110 ) As DateTime)) Begin

			Delete Tab
			From	NLPartyID Tab
			Where	mapJobID = @intJobID
				And	mapJobRunDate = Cast (Convert (VarChar(10),GetDate(),110 ) As DateTime)

			Set @RowCount = @@RowCount

		End

		Set @VarLogMsg = @varLogMsg + ' - ' + Convert (VarChar,@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Delete NLLeaveProtectionEligReason
		*******************************************************************/
		Set @varLogMsg = 'Delete NLLeaveProtectionEligReason'
		Set @RowCount = 0

		If Exists (Select * From NLLeaveProtectionEligReason Where mapJobID = @intJobID And mapJobRunDate = Cast (Convert (VarChar(10),GetDate(),110 ) As DateTime)) Begin

			Delete Tab
			From	NLLeaveProtectionEligReason Tab
			Where	mapJobID = @intJobID
				And	mapJobRunDate = Cast (Convert (VarChar(10),GetDate(),110 ) As DateTime)

			Set @RowCount = @@RowCount

		End

		Set @VarLogMsg = @varLogMsg + ' - ' + Convert (VarChar,@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Delete NLLeaveProtectionEligReason
		*******************************************************************/
		Set @varLogMsg = 'Delete NLLeaveEventActionHistory'
		Set @RowCount = 0

		If Exists (Select * From NLLeaveEventActionHistory Where mapJobID = @intJobID And mapJobRunDate = Cast (Convert (VarChar(10),GetDate(),110 ) As DateTime)) Begin

			Delete Tab
			From	NLLeaveEventActionHistory Tab
			Where	mapJobID = @intJobID
				And	mapJobRunDate = Cast (Convert (VarChar(10),GetDate(),110 ) As DateTime)

			Set @RowCount = @@RowCount

		End

		Set @VarLogMsg = @varLogMsg + ' - ' + Convert (VarChar,@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Delete NLIntermittentAbsence
		*******************************************************************/
		Set @varLogMsg = 'Delete NLIntermittentAbsence'
		Set @RowCount = 0

		If Exists (Select * From NLIntermittentAbsence Where mapJobID = @intJobID And mapJobRunDate = Cast (Convert (VarChar(10),GetDate(),110 ) As DateTime)) Begin

			Delete Tab
			From	NLIntermittentAbsence Tab
			Where	mapJobID = @intJobID
				And	mapJobRunDate = Cast (Convert (VarChar(10),GetDate(),110 ) As DateTime)

			Set @RowCount = @@RowCount

		End

		Set @VarLogMsg = @varLogMsg + ' - ' + Convert (VarChar,@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Delete NLClaimClaimRelationship
		*******************************************************************/
		Set @varLogMsg = 'Delete NLClaimClaimRelationship'
		Set @RowCount = 0

		If Exists (Select * From NLClaimClaimRelationship Where mapJobID = @intJobID And mapJobRunDate = Cast (Convert (VarChar(10),GetDate(),110 ) As DateTime)) Begin

			Delete Tab
			From	NLClaimClaimRelationship Tab
			Where	mapJobID = @intJobID
				And	mapJobRunDate = Cast (Convert (VarChar(10),GetDate(),110 ) As DateTime)

			Set @RowCount = @@RowCount

		End

		Set @VarLogMsg = @varLogMsg + ' - ' + Convert (VarChar,@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Delete NLLeaveDocument
		*******************************************************************/
		Set @varLogMsg = 'Delete NLLeaveDocument'
		Set @RowCount = 0

		If Exists (Select * From NLLeaveDocument Where mapJobID = @intJobID And mapJobRunDate = Cast (Convert (VarChar(10),GetDate(),110 ) As DateTime)) Begin

			Delete Tab
			From	NLLeaveDocument Tab
			Where	mapJobID = @intJobID
				And	mapJobRunDate = Cast (Convert (VarChar(10),GetDate(),110 ) As DateTime)

			Set @RowCount = @@RowCount

		End

		Set @VarLogMsg = @varLogMsg + ' - ' + Convert (VarChar,@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Delete NLLeaveDocumentRevise
		*******************************************************************/
		Set @varLogMsg = 'Delete NLLeaveDocumentRevise'
		Set @RowCount = 0

		If Exists (Select * From NLLeaveDocumentRevise Where mapJobID = @intJobID And mapJobRunDate = Cast (Convert (VarChar(10),GetDate(),110 ) As DateTime)) Begin

			Delete Tab
			From	NLLeaveDocumentRevise Tab
			Where	mapJobID = @intJobID
				And	mapJobRunDate = Cast (Convert (VarChar(10),GetDate(),110 ) As DateTime)

			Set @RowCount = @@RowCount

		End

		Set @VarLogMsg = @varLogMsg + ' - ' + Convert (VarChar,@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Delete NLCoverageClaimCoverage
		*******************************************************************/
		Set @varLogMsg = 'Delete NLCoverageClaimCoverage'
		Set @RowCount = 0

		If Exists (Select * From NLCoverageClaimCoverage Where mapJobID = @intJobID And mapJobRunDate = Cast (Convert (VarChar(10),GetDate(),110 ) As DateTime)) Begin

			Delete Tab
			From	NLCoverageClaimCoverage Tab
			Where	mapJobID = @intJobID
				And	mapJobRunDate = Cast (Convert (VarChar(10),GetDate(),110 ) As DateTime)

			Set @RowCount = @@RowCount

		End

		Set @VarLogMsg = @varLogMsg + ' - ' + Convert (VarChar,@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Delete NLClaimParty
		*******************************************************************/
		Set @varLogMsg = 'Delete NLClaimParty'
		Set @RowCount = 0

		If Exists (Select * From NLClaimParty Where mapJobID = @intJobID And mapJobRunDate = Cast (Convert (VarChar(10),GetDate(),110 ) As DateTime)) Begin

			Delete Tab
			From	NLClaimParty Tab
			Where	mapJobID = @intJobID
				And	mapJobRunDate = Cast (Convert (VarChar(10),GetDate(),110 ) As DateTime)

			Set @RowCount = @@RowCount

		End

		Set @VarLogMsg = @varLogMsg + ' - ' + Convert (VarChar,@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Delete NLCoverageClaimXRefBAS
		*******************************************************************/
		Set @varLogMsg = 'Delete NLCoverageClaimXRefBAS'
		Set @RowCount = 0

		If Exists (Select * From NLCoverageClaimXRefBAS Where mapJobID = @intJobID And mapJobRunDate = Cast (Convert (VarChar(10),GetDate(),110 ) As DateTime)) Begin

			Delete Tab
			From	NLCoverageClaimXRefBAS Tab
			Where	mapJobID = @intJobID
				And	mapJobRunDate = Cast (Convert (VarChar(10),GetDate(),110 ) As DateTime)

			Set @RowCount = @@RowCount

		End

		Set @VarLogMsg = @varLogMsg + ' - ' + Convert (VarChar,@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Delete FMLPolicyHolderReportGroup
		*******************************************************************/
		Set @varLogMsg = 'Delete FMLPolicyHolderReportGroup'
		Set @RowCount = 0

		If Exists (Select * From FMLPolicyHolderReportGroup Where mapJobID = @intJobID And mapJobRunDate = Cast (Convert (VarChar(10),GetDate(),110 ) As DateTime)) Begin

			Delete Tab
			From	FMLPolicyHolderReportGroup Tab
			Where	mapJobID = @intJobID
				And	mapJobRunDate = Cast (Convert (VarChar(10),GetDate(),110 ) As DateTime)

			Set @RowCount = @@RowCount

		End

		Set @VarLogMsg = @varLogMsg + ' - ' + Convert (VarChar,@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

	End Try

	Begin Catch
		--Get the SP Name from the SysObjects Table
		Select @varSPName = OBJECT_NAME(@@PROCID)

		-- Store the Error Message in the var
		Select @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER() as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE() as varchar)

		--This will Raise the Error with the SP Name :: Error Message Set Above
		Set @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

		/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
		*************************************************************************/
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0

		RaisError (@varMessage, 16, 1)

	End Catch
End
Go

Exec DBA.StageToDBO
Go
