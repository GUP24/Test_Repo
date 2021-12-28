Create Procedure [dbo].[sp_TCS_JobLogic_Parexel_T01] (
	@intClientID as int,
	@intJobID as int,
	@intSystemID as int,
	@intJobRunLogID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int)

As Begin

	/******************************************************************
	Purpose : This Proc will run job-specific logic for the TCS feed for Parexel

	Inputs : ClientID
	JobID
	TestMode
	AuditMode
	TrackChanges

	Returns : None

	Authors : Jay Buckley March 25, 2015 TASK0209549

	History : 
			
	Notes :

	*******************************************************************/

	Declare @intError int
	Declare @varMessage varchar(255)
	Declare @varSPName varchar(50)

	Declare @varStoredProc varchar(200)
	Declare @varLogMsg varchar(500)
	Declare @vcRegValue varchar(255)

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
	
	Set @varStoredProc = 'sp_TCS_JobLogic_Parexel_T01'

	Begin Try
	
	/******************************************************************
	Get TCSCustomerNum ber from mapEmployers
	******************************************************************/
	
	Set @varLogMsg = 'Get TCSCustomerNumber from mapEmployers'
	
	Declare @CustNumber int
	Set @CustNumber = (Select SourceExternalID from mapEmployers
		Where mapEmployersID = @intClientID)
	
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

	/******************************************************************
	Create STD & LTD Coverage record - NON USA
		This is done using the Mercer file loaded to DataIOGeneric
		and the infromation is found on mapJobDataConfig
	******************************************************************/
			
	Set @varLogMsg = 'Create Coverage - for EEs on Mercer file - NONUSA'
		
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
		@CustNumber,							-- CustomerNumber
		Generic.Field2,							-- EmployeeID
		carSKPrdPEG.Field5,						-- Product,
		carSKPrdPEG.Field6,						-- Policy,
		carSKPrdPEG.Field7,						-- Division
		carSKPrdPEG.Field8,						-- PolicyEligibilityGroupClass,
		carSKPrdPEG.Field9,						-- Choice,
		Convert(VarChar,Cast(Generic.Field15 As DateTime),101),		-- EffectiveDateofEmployeeCoverage,
		NULL,								-- CoverageTerminationDate,
		Case								-- Earnings,
			When Generic.Field14 = 'STD' AND Generic.Field10 = 'HOUR'
				Then Replace(Right('000000000'+ Convert(Varchar,Cast(Generic.Field9 as Money)*Generic.Field11),9),'.','')
			When Generic.Field14 = 'STD' AND Generic.Field10 = 'YEAR'
				Then Replace(Right('000000000'+ Convert(Varchar,Cast(Generic.Field9 as Money)/52),9),'.','')
			When Generic.Field14 LIKE '%LTD%' AND Generic.Field10 = 'HOUR'
				Then Replace(Right('000000000'+ Convert(Varchar,((Cast(Generic.Field9 as Money)*Generic.Field11)*52)/12),9),'.','')
			When Generic.Field14 LIKE '%LTD%' AND Generic.Field10 = 'YEAR'
				Then Replace(Right('000000000'+ Convert(Varchar,Cast(Generic.Field9 as Money)/12),9),'.','')
			ELSE '000000000'
		End,
		carSKPrdPEG.Field10,						-- EarningsPeriod,
		carSKPrdPEG.Field11						-- EmployeePostTaxContribution
	From DataIOGeneric Generic
		INNER JOIN mapJobDataConfig carSKPrdPEG
			On Generic.mapJobID = carSKPrdPEG.mapJobID
			AND carSKPrdPEG.ActiveConfiguration = 1
			And carSKPrdPEG.Field1 is NULL
			And carSKPrdPEG.Field2 is NULL
			And carSKPrdPEG.Field3 = Generic.Field13
			And carSKPrdPEG.Field4 = Generic.Field14
	  WHERE Generic.mapJobID = @intJobID
	  	AND Generic.Field8 <> 'USA'
	   		
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
	
	/******************************************************************
	Create STD & LTD Coverage record - USA
		This is done using the Mercer file loaded to DataIOGeneric
		and the infromation is found on mapJobDataConfig
	******************************************************************/
			
	Set @varLogMsg = 'Create Coverage - for EEs on Mercer file - USA'
		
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
		@CustNumber,							-- CustomerNumber
		Generic.Field2,							-- EmployeeID
		carSKPrdPEG.Field5,						-- Product,
		carSKPrdPEG.Field6,						-- Policy,
		carSKPrdPEG.Field7,						-- Division
		carSKPrdPEG.Field8,						-- PolicyEligibilityGroupClass,
		carSKPrdPEG.Field9,						-- Choice,
		Convert(VarChar,Cast(Generic.Field15 As DateTime),101),		-- EffectiveDateofEmployeeCoverage,
		NULL,								-- CoverageTerminationDate,
		Case								-- Earnings,
			When Generic.Field14 = 'STD' AND Generic.Field10 = 'HOUR'
				Then Replace(Right('000000000'+ Convert(Varchar,Cast(Generic.Field9 as Money)*Generic.Field11),9),'.','')
			When Generic.Field14 = 'STD' AND Generic.Field10 = 'YEAR'
				Then Replace(Right('000000000'+ Convert(Varchar,Cast(Generic.Field9 as Money)/52),9),'.','')
			When Generic.Field14 LIKE '%LTD%' AND Generic.Field10 = 'HOUR'
				Then Replace(Right('000000000'+ Convert(Varchar,((Cast(Generic.Field9 as Money)*Generic.Field11)*52)/12),9),'.','')
			When Generic.Field14 LIKE '%LTD%' AND Generic.Field10 = 'YEAR'
				Then Replace(Right('000000000'+ Convert(Varchar,Cast(Generic.Field9 as Money)/12),9),'.','')
			ELSE '000000000'
		End,
		carSKPrdPEG.Field10,						-- EarningsPeriod,
		carSKPrdPEG.Field11						-- EmployeePostTaxContribution
	From DataIOGeneric Generic
		INNER JOIN mapJobDataConfig carSKPrdPEG
			On Generic.mapJobID = carSKPrdPEG.mapJobID
			AND carSKPrdPEG.ActiveConfiguration = 1
			And carSKPrdPEG.Field1 is NULL
			And carSKPrdPEG.Field2 = 'USA'
			And carSKPrdPEG.Field3 = Generic.Field13
			And carSKPrdPEG.Field4 = Generic.Field14
	  WHERE Generic.mapJobID = @intJobID
	  	AND Generic.Field8 = 'USA'
	   		
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
	
	/******************************************************************
	Update Coverage record for USA records
	******************************************************************/
			
	Set @varLogMsg = 'Update Coverage - for EEs on Mercer file - USA'
	
	UPDATE COV
	Set COV.Division = carSKPrdPEG.Field7,
		COV.PolicyEligibilityGroupClass = carSKPrdPEG.Field8,
		COV.Choice = carSKPrdPEG.Field9,
		COV.EmployeePostTaxContribution = carSKPrdPEG.Field11
	From DataIOTCSCoverage COV
		INNER JOIN DataIOGeneric GEN
			On COV.mapJobID = GEN.mapJobID
			And COV.EmployeeID = GEN.Field2
			And GEN.Field8 = 'USA'
		INNER JOIN mapJobDataConfig carSKPrdPEG
			On carSKPrdPEG.mapJobID = GEN.mapJobID
			AND carSKPrdPEG.ActiveConfiguration = 1
			And carSKPrdPEG.Field1 = GEN.Field7
			And carSKPrdPEG.Field2 = 'USA'
			And carSKPrdPEG.Field3 = GEN.Field13
			And carSKPrdPEG.Field4 = GEN.Field14
			And carSKPrdPEG.Field5 = COV.Product
	WHERE COV.mapJobID = @intJobID
		AND COV.Product <> '0008'
	
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
	
	/******************************************************************
	Update Trailer Counts
	*******************************************************************/
	Set @varLogMsg = 'Update Trailer Counts'
	EXEC sp_TCS_DataIO_Update_TrailerCounts @intClientID, @intJobID, @intJobRunLogID                                                

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	End Try
	
	Begin Catch
	
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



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
