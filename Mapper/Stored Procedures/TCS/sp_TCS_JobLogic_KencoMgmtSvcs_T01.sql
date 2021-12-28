Create Procedure [dbo].[sp_TCS_JobLogic_KencoMgmtSvcs_T01] (
	@intClientID as int,
	@intJobID as int,
	@intSystemID as int,
	@intJobRunLogID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int)

As Begin

	/******************************************************************
	Purpose : This Proc will run job-specific logic for the TCS feed for Kenco Management Services LLC

	Inputs : ClientID	22149
	JobID:			5438	
	TestMode
	AuditMode
	TrackChanges

	Returns : None

	Authors : Jay Buckley November 15, 2017 December 16, 2016 TASK0200394

	History : 
			
	Notes :

	*******************************************************************/

	Declare @intError int
	Declare @varMessage varchar(255)
	Declare @varSPName varchar(50)

	Declare @varStoredProc varchar(200)
	Declare @varLogMsg varchar(500)
	Declare @vcRegValue varchar(255)
	Declare @dteRunDate datetime

	/*
	Declare @intClientID int
	Declare @intJobID int
	Declare @intJobRunLogID int
	Declare @intTestMode int
	Declare @intAuditMode int
	Declare @intTrackChanges int

	SET @intClientID = 20019
	SET @intJobID = 1449
	SET @intJobRunLogID = -1
	SET @intTestMode = 1
	SET @intAuditMode = 0
	SET @intTrackChanges = 0
	*/
	
	Set @varStoredProc = 'sp_TCS_JobLogic_KencoMgmtSvcs_T01'

	Begin Try
	
	/******************************************************************                                                                        
	  Update Coverage record to add Division
	*******************************************************************/    
	SET @varLogMsg = 'Update Coverage - add Division from JDC Table'
	
	UPDATE COV
	
	Set COV.Division =
		Case
			When Cov.Product = JDC.Field3 Then JDC.Field5
			When Cov.Product = JDC.Field6 Then JDC.Field8
			When Cov.Product = JDC.Field9 Then JDC.Field11
		End
	FROM DataIOTCSCoverage COV
	
	INNER JOIN DataIOGeneric GEN
		On GEN.mapClientID = COV.mapClientID 
		And GEN.mapJobID = COV.mapJobID
		And Right(GEN.Field3,6) = COV.EmployeeID
		
	INNER JOIN mapJobDataConfig JDC
		On JDC.mapClientID = COV.mapClientID 
		And JDC.mapJobID = COV.mapJobID
		And JDC.ActiveConfiguration = 1
		And JDC.Field1 = Left(GEN.Field3,6)
		
	WHERE COV.mapClientID = @intClientID
		AND COV.mapJobID = @intJobID  
		AND COV.mapDirectionFlag = 0
		AND COV.mapErrorCode IS NULL		
	
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
	
	--- Added 2018-04-23 Jay Buckley TASK0240752
	/******************************************************************
	Create DBL Coverage record when the employee has a work state of NY
	*******************************************************************/
	Set @varLogMsg = 'Create Coverage - for EEs with work state of NY'

	Insert Into DataIOTCSCoverage (
		mapDataChangeDate,
		mapJobID,
		mapJobRunLogID,
		mapDirectionFlag,
		mapSystemID,
		mapClientID,
		RecordType,
		CustomerNumber,
		EmployeeID,
		Product,
		Policy,
		Division,
		PolicyEligibilityGroupClass,
		Choice,
		EffectiveDateofEmployeeCoverage,
		CoverageTerminationDate,
		Earnings,
		EarningsPeriod,
		EmployeePostTaxContribution)
	Select Distinct
		GetDate (),
		@intJobID,
		@intJobRunLogID,
		0,
		@intSystemID,
		@intClientID,
		'03',
		Demo.CustomerNumber,
		Demo.EmployeeID,										-- EmployeeID
		'0008',													-- Product,
		'00426593',												-- Policy,
		'0001',													-- Division,
		'001',													-- PolicyEligibilityGroupClass,
		'01',													-- Choice,
		COVE.EffectiveDateofEmployeeCoverage,					-- EffectiveDateofEmployeeCoverage,
		NULL,													-- CoverageTerminationDate,
		'00000000',												-- Earnings,
		'WK ',													-- EarningsPeriod,
		'000000'												-- EmployeePostTaxContribution
	From DataIOTCSDemo Demo
	Inner Join DataIOTCSCoverage COVE
			On COVE.mapJobID = Demo.mapJobID
				AND COVE.EmployeeID = Demo.EmployeeID
				AND COVE.Product = '0031'
		WHERE Demo.mapJobID = @intJobID
			AND WorkStateProvince = 'NY'
			AND COVE.CoverageTerminationDate is NULL
		
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
	--- End Added 2018-04-23 Jay Buckley TASK0240752
	
	/******************************************************************                                                                        
	  Update FMLA2 record to add Office Name and Reporting Group
	*******************************************************************/    
	SET @varLogMsg = 'Update Coverage - add Office Name and Reporting Group from JDC Table'
	
	UPDATE FML2
	
	Set FML2.OfficeName = JDC.Field2,
		FML2.ReportingGroup = JDC.Field12
	FROM DataIOTCSFMLA2 FML2
	
	INNER JOIN DataIOGeneric GEN
		On GEN.mapClientID = FML2.mapClientID 
		And GEN.mapJobID = FML2.mapJobID
		And Right(GEN.Field3,6) = FML2.EmployeeID
		
	INNER JOIN mapJobDataConfig JDC
		On JDC.mapClientID = FML2.mapClientID 
		And JDC.mapJobID = FML2.mapJobID
		And JDC.ActiveConfiguration = 1
		And JDC.Field1 = Left(GEN.Field3,6)
		
	WHERE FML2.mapClientID = @intClientID
		AND FML2.mapJobID = @intJobID  
		AND FML2.mapDirectionFlag = 0
		AND FML2.mapErrorCode IS NULL		
	
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
	
	/******************************************************************                                                                        
	  Update Trailer Counts                                                                        
	*******************************************************************/    
	
	SET @varLogMsg = 'Update Trailer - Counts Update'
	EXEC sp_TCS_DataIO_Update_TrailerCounts @intClientID, @intJobID, @intJobRunLogID                                                
	                                                 
	EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
	
	End Try
	
	Begin Catch
	
	--Get the SP name
	Select @varSPName = object_name(@@procid)

	-- Store the Error Message in the var
	Select @varMessage =
	Case @intError
		When 10 Then 'Error at ' + @varLogMsg
		Else 'General Error at #' + Cast(@intError as varchar)
	End

	--This will Raise the Error with the SP Name :: Error Message Set Above
	Set @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

	/*************************************************************************
	Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0, 0
	RaisError (@varMessage, 16, 1)

	End Catch
	
End


go
dba.stagetodbo
go
