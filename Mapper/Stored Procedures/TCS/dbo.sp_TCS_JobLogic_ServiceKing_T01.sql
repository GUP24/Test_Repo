Create Procedure stage.sp_TCS_JobLogic_ServiceKing_T01 (
	@intClientID as int,
	@intJobID as int,
	@intSystemID as int,
	@intJobRunLogID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int)

As Begin

	/******************************************************************
	Purpose : This Proc will run job-specific logic for the TCS feed for ServiceKing

	Inputs : ClientID
	JobID
	TestMode
	AuditMode
	TrackChanges

	Returns : None

	Authors : Jay Buckley March 25, 2015 QC#201528

	History : Jay Buckley June 23, 2016 QC#201528 cahnged to create 03 records from Mercer file
				even when there is no EE on ADP.
		Jay Buckley & Rachel Farris November 23, 2016 QC #206919 update to add Division from Config table and default repoting group to 000001.
		Jay Buckley December 29, 2016 added code to set mapErrorCode on Coverage record for Choice 01 when matching 02 record found.
		Jay Buckley June 20, 2018 TASK0253376 changed earnings calculation to use Benefit Earnings instead of Earnings from the Mercer file. 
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
	
	Set @varStoredProc = 'sp_TCS_JobLogic_ServiceKing_T01'

	Begin Try
	
	/******************************************************************          
	  Update Date of Last Salary change for EEs with a match on the Mercer file.
	******************************************************************/          
	SET @varLogMsg = 'Update Demo - DateofLastSalarayChange'          
	          
	UPDATE Demo
		Set DateofLastSalaryChange = Convert (VarChar,Cast (Generic.Field18 As DateTime),101)
	FROM DataIOTCSDemo Demo
		Inner Join DataIOGeneric Generic
			On Generic.mapJobID = Demo.mapJobID
				AND Replace(Generic.Field2,'-','') = Demo.EmployeeTaxpayerID
	WHERE Demo.mapJobID = @intJobID
		AND Demo.mapDirectionFlag = 0
	
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
	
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
		Demo.EmployeeID,			-- EmployeeID
		'0008',					-- Product,
		'00467054',				-- Policy,
		'0001',					-- Division,
		'001',					-- PolicyEligibilityGroupClass,
		'01',					-- Choice,
		Case					-- EffectiveDateofEmployeeCoverage,
			When SUBSTRING(HireDate, 7,4) + SUBSTRING(HireDate, 1,2) + SUBSTRING(HireDate, 4,2)
					> '20140601' 
				Then Convert(VarChar,Cast(Demo.HireDate As DateTime),101)
			Else '06/01/2014'
		End,	
		'          ',				-- CoverageTerminationDate,
		'00000000',				-- Earnings,
		'WK ',					-- EarningsPeriod,
		'099999'				-- EmployeePostTaxContribution
	From DataIOTCSDemo Demo
	WHERE Demo.mapJobID = @intJobID
		AND Demo.mapDirectionFlag = 1
		AND WorkStateProvince = 'NY'
		
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
	
	/******************************************************************
	Create STD & LTD Coverage record 
		This is done when there is a record on the mercer file
		when there is a match between ADP and Mercer
		and the infromation is found on mapJobDataConfig	
	******************************************************************/
			
	Set @varLogMsg = 'Create Coverage - for EEs on Mercer file'
		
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
		---Demo.CustomerNumber,
		---Demo.EmployeeID,
		'330949954',							-- CustomerNumber
		Generic.Field1,							-- EmployeeID
		carSKPrdPEG.Field2,						-- Product,
		carSKPrdPEG.Field3,						-- Policy,
--changed 5/20	carSKDiv.Field2,						-- Division,
--changed 11/23/2016		RIGHT('0000' + Generic.Field12, 4),		-- Division
--- Added division to Config table which required the renumbering of each field
		carSKPrdPEG.Field4,						-- Division
		carSKPrdPEG.Field5,						-- PolicyEligibilityGroupClass,
		carSKPrdPEG.Field6,						-- Choice,
		Convert(VarChar,Cast(Generic.Field22 As DateTime),101),		-- EffectiveDateofEmployeeCoverage,
		Convert(VarChar,Cast(Generic.Field23 As DateTime),101),		-- CoverageTerminationDate,
		Case								-- Earnings,
			When carSKPrdPEG.Field7 = 'WK '
				---Then Replace(Right('000000000'+ Convert(Varchar,Cast(Generic.Field24 as Money)/52),9),'.','') TASK0253376
				---Else Replace(Right('000000000'+ Convert(Varchar,Cast(Generic.Field24 as Money)/12),9),'.','') TASK0253376
				Then Replace(Right('000000000'+ Convert(Varchar,Cast(Generic.Field25 as Money)/52),9),'.','')		---TASK0253376
				Else Replace(Right('000000000'+ Convert(Varchar,Cast(Generic.Field25 as Money)/12),9),'.','')		---TASK0253376
			End,
		carSKPrdPEG.Field7,						-- EarningsPeriod,
		carSKPrdPEG.Field8						-- EmployeePostTaxContribution
	From DataIOGeneric Generic
--		Inner Join DataIOTCSDemo Demo
--			On Generic.mapJobID = Demo.mapJobID
--			AND Replace(Generic.Field2,'-','') = Demo.EmployeeTaxpayerID
--		INNER JOIN mapJobDataConfig carSKDiv
--			On Generic.mapJobID = carSKDiv.mapJobID
--			AND carSKDiv.ActiveConfiguration = 1
--			And carSKDiv.Field1 = Generic.Field12
		INNER JOIN mapJobDataConfig carSKPrdPEG
			On Generic.mapJobID = carSKPrdPEG.mapJobID
			AND carSKPrdPEG.ActiveConfiguration = 1
			And carSKPrdPEG.Field1 = SUBSTRING(Generic.Field19, 6, 14)	--- JB 2016-06-02
	   	WHERE Generic.mapJobID = @intJobID
	   		AND Generic.Field1 <> 'Employer Assigned Id'
				
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
	
	/******************************************************************                                                                        
	  Update Coverage record to error out Choice 01 when there is an 02 - Added 12/28/2016
	*******************************************************************/    
	SET @varLogMsg = 'Update Coverage - Error Choice 01 When matching 02'
	UPDATE Cover1  
	Set mapErrorCode = 99  
		FROM DataIOTCSCoverage Cover1
	WHERE Cover1.mapClientID = @intClientID
		AND Cover1.mapJobID = @intJobID  
		AND Cover1.mapDirectionFlag = 0
		AND Cover1.Choice = '01' 
		AND Exists (Select Cover2.EmployeeID from DataIOTCSCoverage Cover2
			WHERE Cover2.mapClientID = @intClientID
				AND Cover2.mapJobID = @intJobID  
				AND Cover2.mapDirectionFlag = 0
				AND Cover2.EmployeeID = Cover1.EmployeeID
				AND Cover2.Product = Cover1.Product
				AND Cover2.Policy = Cover1.Policy
				AND Cover2.Division = Cover1.Division
				AND Cover2.PolicyEligibilityGroupClass = Cover1.PolicyEligibilityGroupClass
				AND Cover2.Choice = '02')
		
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
	
	/******************************************************************          
	  Default Reporting group to '000001' in FMLA records.		added 11/23/2016 by Rachel and Jay
	******************************************************************/          
	SET @varLogMsg = 'Update FMLA2 - ReportingGroupDefault'          
		          
	UPDATE FMLA2
		Set FMLA2.ReportingGroup = '000001'
	FROM DataIOTCSFMLA2 FMLA2
		WHERE FMLA2.mapJobID = @intJobID
		AND FMLA2.mapDirectionFlag = 0
		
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
	
	--Get the SP Name from the SysObjects Table
	Select @varSPName = Name
	From SysObjects
	Where ID = @@PROCID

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
Go

Exec dba.stagetodbo
Go