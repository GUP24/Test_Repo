Create Procedure [STAGE].[sp_JobLogic_bSwift_CityofMansfield_eEnroll2]
	(
		@intClientID		as int,
		@intJobID			as int,
		@intSystemID		as int,
		@intLogLoadID		as int,
		@intTestMode		as int,
		@intAuditMode		as int,
		@intTrackChanges	as int
	)

As Begin

/******************************************************************
Purpose : Update MemberID's and Data coming in from MemberCoverage to stop PlanID being used as a Keyfield
          Update Spouse information
          Update PlanID information for a number of fields specific to each PlanID
Inputs  :	ClientID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges

Returns :	None

Authors : Sean Macklin		30-May-2013

History :

Notes :
*******************************************************************/
	Declare @intError		int
	Declare @varMessage		varchar(255)
	Declare @varSPName		varchar(50)
	Declare @varStoredProc	varchar(200)
	Declare @varLogMsg		varchar(200)
	Set NoCount On

	Begin Try
		Set @varStoredProc = 'sp_JobLogic_bSwift_CityofMansfield_eEnroll2'

		-- Update Data coming in from MemberCoverage to stop PlanID being used as a Keyfield
		Set @varLogMsg = 'Update MemberCoverage Data'
		Update DataIO                  
			Set DataIO.BenefitID1 = 'LM',
				DataIO.PlanCode1 = '5.0N22',
				DataIO.BenefitTermDate1 = Convert (varchar, MC.CoverageEndDate, 101),
				DataIO.BenefitSelectionAmount1 = Case When MC.PendingCoverageFlag = 1 Then MC.CoverageAmount1 End,
				DataIO.BenefitQualifyingDate1 = Convert (varchar, MC.CoverageCostChangeDate, 101)                 
		From DataIOeEnroll DataIO
		Inner Join DataIOMemberCoverage MC
			On DataIO.MemberID = MC.MemberID
			And DataIO.mapJobID = MC.mapJobID
		Where	MC.PlanID = 90384
			And DataIO.mapJobID = @intJobID
			And MC.mapErrorCode IS NULL

		Update DataIO                  
			Set DataIO.BenefitID2 = 'LS',
				DataIO.PlanCode2 = '5.AN47',
				DataIO.BenefitTermDate2 = Convert (varchar, MC.CoverageEndDate, 101),
				DataIO.BenefitSelectionAmount2 = Case When MC.PendingCoverageFlag = 1 Then MC.CoverageAmount1 End,
				DataIO.BenefitQualifyingDate2 = Convert (varchar, MC.CoverageCostChangeDate, 101),
				DataIO.SpouseCoverage = 'Y'
		From DataIOeEnroll DataIO
		Inner Join DataIOMemberCoverage MC
			On DataIO.MemberID = MC.MemberID
			And DataIO.mapJobID = MC.mapJobID
		Where	MC.PlanID = 90386
			And DataIO.mapJobID = @intJobID
			And MC.mapErrorCode IS NULL

		Update DataIO                  
			Set DataIO.BenefitID3 = 'LC',
				DataIO.PlanCode3 = '5.0M04',
				DataIO.BenefitTermDate3 = Convert (varchar, MC.CoverageEndDate, 101),
				DataIO.BenefitSelectionAmount3 = Case When MC.PendingCoverageFlag = 1 Then MC.CoverageAmount1 End,
				DataIO.BenefitQualifyingDate3 = Convert (varchar, MC.CoverageCostChangeDate, 101),
				DataIO.ChildCoverage = 'Y'
		From DataIOeEnroll DataIO
		Inner Join DataIOMemberCoverage MC
			On DataIO.MemberID = MC.MemberID
			And DataIO.mapJobID = MC.mapJobID
		Where	MC.PlanID = 90388
			And DataIO.mapJobID = @intJobID
			And MC.mapErrorCode IS NULL

		Update DataIO                  
			Set DataIO.BenefitID4 = 'AM',
				DataIO.PlanCode4 = '5.0S17',
				DataIO.BenefitTermDate4 = Convert (varchar, MC.CoverageEndDate, 101),
				DataIO.BenefitSelectionAmount4 = Case When MC.PendingCoverageFlag = 1 Then MC.CoverageAmount1 End,
				DataIO.BenefitQualifyingDate4 = Convert (varchar, MC.CoverageCostChangeDate, 101)                 
		From DataIOeEnroll DataIO
		Inner Join DataIOMemberCoverage MC
			On DataIO.MemberID = MC.MemberID
			And DataIO.mapJobID = MC.mapJobID
		Where	MC.PlanID = 90391
			And DataIO.mapJobID = @intJobID
			And MC.mapErrorCode IS NULL

		Update DataIO                  
			Set DataIO.BenefitID5 = 'AS',
				DataIO.PlanCode5 = '5.0L02',
				DataIO.BenefitTermDate5 = Convert (varchar, MC.CoverageEndDate, 101),
				DataIO.BenefitSelectionAmount5 = Case When MC.PendingCoverageFlag = 1 Then MC.CoverageAmount1 End,
				DataIO.BenefitQualifyingDate5 = Convert (varchar, MC.CoverageCostChangeDate, 101),
				DataIO.SpouseCoverage = 'Y'
		From DataIOeEnroll DataIO
		Inner Join DataIOMemberCoverage MC
			On DataIO.MemberID = MC.MemberID
			And DataIO.mapJobID = MC.mapJobID
		Where	MC.PlanID = 90392
			And DataIO.mapJobID = @intJobID
			And MC.mapErrorCode IS NULL

		-- Update Spouse Data

		Update DataIO
			Set DataIO.SpouseFirstName = ME.NameFirst,
				DataIO.SpouseGDR = ME.GenderCode,
				DataIO.SpouseDOB = Convert (varchar, ME.BirthDate, 101)
		From DataIOeEnroll DataIO
		Inner Join DataIOMember ME
		On	DataIO.mapJobID = ME.mapJobID
		And DataIO.SubscriberID = ME.SubscriberID
		Where	DataIO.mapJobID = @intJobID
			And	ME.RelationCode IN (7,8)
			And	ME.mapErrorCode IS NULL

	End Try
	                                          
	Begin Catch
		--Get the SP Name                                          
		SELECT @varSPName = OBJECT_NAME(@@PROCID)                                          

		-- Store the Error Message in the var                             
		SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)                                          

		--This will Raise the Error with the SP Name :: Error Message Set Above                                          
		SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')                                          

		/*************************************************************************                                          
		Log Error and Conclude Job Logging to mapDataProcessorMonitor                                 *************************************************************************/                                          
		EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, 'Error', @varMessage, 0 ,0                                          
		RAISERROR(@varMessage, 16, 1)                                          

	End Catch
End 

go
dba.stagetodbo
go
