Create Procedure stage.sp_TCS_JobLogic_CBSRadio_T01 (
	@intClientID as int,
	@intJobID as int,
	@intSystemID as int,
	@intJobRunLogID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int)

As Begin

	/******************************************************************
	Purpose : This Proc will run job-specific logic for the TCS feed for CBS Radio

	Inputs : ClientID
	JobID
	TestMode
	AuditMode
	TrackChanges

	Returns : None

	Authors : Gopala January 1, 2017 QC#207053

	History : R.Farris July 6,2017  QC#207554
			1.  Prevent duplicate coverage records for NY/NJ WorkState
			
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
	
	Set @varStoredProc = 'sp_TCS_JobLogic_CBSRadio_T01'

	Begin Try
	
		/******************************************************************                                                                    
	
		  Set Run Date                                                                    
	
		*******************************************************************/                                                                     
		SET @varLogMsg = 'Set Run Date'                                                            

		EXEC sp_mapGetDBRegValue @intClientID,                                                           
			@intJobID,                                                           
			'JobRunDate',                           
			@vcRegValue OUTPUT                                                          
	
		IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0)                                                          
		BEGIN                                                          
			SET @dteRunDate = CONVERT (VARCHAR(10),getdate(),101)                                                         
		END                                                
		ELSE                                                          
		BEGIN                                                       
			SET @dteRunDate = CONVERT(datetime, @vcRegValue)                                              
		END

	
	

	
	/******************************************************************
	Create STD & LTD Coverage record 
	******************************************************************/
			
	Set @varLogMsg = 'Create Coverage - for EEs on CBS Radio file'
		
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
		Demo.EmployeeID,						-- EmployeeID
		carSKPrdPEG.Field3,						-- Product,
		carSKPrdPEG.Field4,						-- Policy,
		carSKPrdPEG.Field5,						-- Division
		NULL,								-- PolicyEligibilityGroupClass,
		carSKPrdPEG.Field6,						-- Choice,
		Convert(VarChar,Cast(Generic.Field22 As DateTime),101)	,	-- EffectiveDateofEmployeeCoverage,
		Convert(VarChar,Cast(Generic.Field23 As DateTime),101),		-- CoverageTerminationDate,
		Case								-- Earnings,
			WHEN carSKPrdPEG.Field3 = '0469' THEN '00000000'
			WHEN carSKPrdPEG.Field3 IN ('0008','0043') THEN '00000000'
			ELSE ISNULL(REPLACE(STR(REPLACE(CONVERT(DECIMAL(10,2),ROUND(CONVERT(DECIMAL(12,4), CONVERT(MONEY,GENERIC.Field24, 2))/12,2,1)),'.',''),8), ' ', '0'),'00000000')
			End,
		Case								-- EarningsPeriod,
			When carSKPrdPEG.Field3 = '0015'
				Then 'MO'
				Else 'WK'
			End,
		carSKPrdPEG.Field7						-- EmployeePostTaxContribution
	From DataIOGeneric Generic
		Inner Join DataIOTCSDemo Demo
			On Generic.mapJobID = Demo.mapJobID
			AND Generic.Field1 = Demo.EmployeeID
		INNER JOIN mapJobDataConfig carSKPrdPEG
			On Generic.mapJobID = carSKPrdPEG.mapJobID
			AND carSKPrdPEG.ActiveConfiguration = 1
			And carSKPrdPEG.Field1 = Generic.Field30
			And carSKPrdPEG.Field2 = Generic.Field19
	   	WHERE Generic.mapJobID = @intJobID
				
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 


	/******************************************************************
	Create STD & LTD Coverage record for NY and NJ (prod 0043 and 0008)
	******************************************************************/
			
	Set @varLogMsg = 'Create Coverage - for EEs on CBS Radio file'
		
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
		Demo.EmployeeID,						-- EmployeeID
		Case									-- Product
			WHEN Demo.WorkStateProvince = 'NY' THEN '0008'
			WHEN Demo.WorkStateProvince = 'NJ' THEN '0043'
		end,
		Null,								-- Policy,
		Null,								-- Division
		'001',								-- PolicyEligibilityGroupClass,
		Null,								-- Choice,
		-- R.Farris QC#207554 - Use Date of Hire for 0043 & 0008 products
		--Convert(VarChar,Cast(Generic.Field22 As DateTime),101),		-- EffectiveDateofEmployeeCoverage,
		Convert(VarChar,Cast(Generic.Field16 as Datetime),101),
		Convert(VarChar,Cast(Generic.Field23 As DateTime),101),		-- CoverageTerminationDate,
		'0000000',							-- Earnings,
		'WK',								-- EarningsPeriod,
		Null								-- EmployeePostTaxContribution
	From DataIOGeneric Generic
		Inner Join DataIOTCSDemo Demo
			On Generic.mapJobID = Demo.mapJobID
			AND Generic.Field1 = Demo.EmployeeID
			AND Demo.WorkStateProvince in ('NJ', 'NY')
	   	WHERE Generic.mapJobID = @intJobID
				
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 


	/******************************************************************
	Update Coverage record for NY and NJ (prod 0043 and 0008)
	******************************************************************/

	update  Cov
		SET 
		Policy = carSKPrdPEG.Field4,						-- Policy,
		Division = carSKPrdPEG.Field5,						-- Division
		PolicyEligibilityGroupClass = '001',					-- PolicyEligibilityGroupClass,
		Choice = carSKPrdPEG.Field6,						-- Choice,
		-- R.Farris QC#207554 - Use Date of Hire for 0043 & 0008 products
		--EffectiveDateofEmployeeCoverage = Convert(VarChar,Cast(Generic.Field22 As DateTime),101),	-- EffectiveDateofEmployeeCoverage,
		EffectiveDateofEmployeeCoverage = Convert(VarChar,Cast(Generic.Field16 As DateTime),101),	-- Date of Hire,
		CoverageTerminationDate = Convert(VarChar,Cast(Generic.Field23 As DateTime),101),	-- CoverageTerminationDate,
		Earnings = '00000000',							-- Earnings,
		EarningsPeriod = 'WK',							-- EarningsPeriod,
		EmployeePostTaxContribution = carSKPrdPEG.Field7			-- EmployeePostTaxContribution
	From DataIOTCSCoverage Cov
		Inner Join DataIOGeneric Generic
			On Cov.mapJobID = Generic.mapJobID
			AND Cov.EmployeeID = Generic.Field1 
		Inner Join DataIOTCSDemo Demo
			On Generic.mapJobID = Demo.mapJobID
			AND Generic.Field1 = Demo.EmployeeID
			AND Demo.WorkStateProvince in ('NJ', 'NY')
		INNER JOIN mapJobDataConfig carSKPrdPEG
			On Generic.mapJobID = carSKPrdPEG.mapJobID
			AND carSKPrdPEG.ActiveConfiguration = 1
			And carSKPrdPEG.Field1 = Generic.Field30
			And carSKPrdPEG.Field2 IS NULL
	   	WHERE Generic.mapJobID = @intJobID
	   		AND Cov.Product IN ('0008', '0043')

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
	
	/******************************************************************
	Update PEG Mapping STD
	******************************************************************/
	
	Set @varLogMsg = 'Update PEG Mapping - STD'

	UPDATE Cov
		SET PolicyEligibilityGroupClass = 
			CASE	WHEN DATEDIFF(dd, convert(datetime,Demo.HireDate), @dteRunDate)/365.0 < 1 THEN '004'
					WHEN (DATEDIFF(dd, convert(datetime,Demo.HireDate), @dteRunDate)/365.0 >= 1) AND (DATEDIFF(dd, convert(datetime,Demo.HireDate), @dteRunDate)/365.0 < 5) THEN '003'
					WHEN (DATEDIFF(dd, convert(datetime,Demo.HireDate), @dteRunDate)/365.0 >= 5) AND (DATEDIFF(dd, convert(datetime,Demo.HireDate), @dteRunDate)/365.0 < 10) THEN '002'
					WHEN (DATEDIFF(dd, convert(datetime,Demo.HireDate), @dteRunDate)/365.0 >= 10)  THEN '001'
			END
	FROM 	DataIOTCSCoverage Cov
		Inner Join DataIOTCSDemo Demo
			On Cov.mapJobID = Demo.mapJobID
			AND Cov.EmployeeID = Demo.EmployeeID
		INNER JOIN mapJobDataConfigDetail carSKDetail
			On Cov.mapJobID = carSKDetail.mapJobID
			AND carSKDetail.Field3 = 'SISTDPEG'
		INNER JOIN mapJobDataConfig carSKPrdPEG
			On Cov.mapJobID = carSKPrdPEG.mapJobID
			AND carSKPrdPEG.ActiveConfiguration = 1
			AND carSKPrdPEG.Field4 = Cov.Product
			and carSKPrdPEG.mapJobDataConfigDetailID = carSKDetail.mapJobDataConfigDetailID
--			And DATEDIFF(dd, convert(datetime,Demo.HireDate), @dteRunDate)/365.0 < carSKPrdPeg.Field2
--			And DATEDIFF(dd, convert(datetime,Demo.HireDate), @dteRunDate)/365.0 >= carSKPrdPeg.Field1
		WHERE Cov.mapJobID = @intJobID

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

	/******************************************************************
	Update PEG Mapping LTD
	******************************************************************/
	
	Set @varLogMsg = 'Update PEG Mapping - LTD'

	UPDATE Cov
		SET PolicyEligibilityGroupClass = 
			CASE 
				WHEN cast(Generic.Field24 as numeric) >= 150000 THEN '001'
			    	WHEN cast(Generic.Field24 as numeric) < 150000 THEN '002'
			END
	FROM 	DataIOTCSCoverage Cov
		Inner Join DataIOGeneric Generic
			On Cov.mapJobID = Generic.mapJobID
			AND Cov.EmployeeID = Generic.Field1 
	WHERE Cov.mapJobID = @intJobID
	AND Cov.Product = '0015'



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
