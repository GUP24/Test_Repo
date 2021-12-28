create Procedure stage.sp_TCS_JobLogic_Kindred_T01 (
	@intClientID as int,
	@intJobID as int,
	@intSystemID as int,
	@intJobRunLogID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int)

As Begin

	/******************************************************************
	Purpose : This Proc will run job-specific logic for the TCS feed for Kindred

	Inputs : ClientID
	JobID
	TestMode
	AuditMode
	TrackChanges

	Returns : None

	Authors : Larry Huse 11/10/15 QC #204665

	History : Gopala 12/14/2018 RITM0234571 Added Critical Illness fields for product 0822
			
	Notes :

	*******************************************************************/

	Declare @intError int
	Declare @varMessage varchar(255)
	Declare @varSPName varchar(50)

	Declare @varStoredProc varchar(200)
	Declare @varLogMsg varchar(500)
	Declare @vcRegValue varchar(255)

	DECLARE @intTotalIndividualBasicDataRecords int
	DECLARE @intTotalCoverageRecords int
	DECLARE @intTotalPaymentDeductionRecords int
	DECLARE @intTotalFMLA1DataRecords int
	DECLARE @intTotalFMLA2DataRecords int

	declare @dteRunDate datetime
	declare @intJobDataConfigDetailID int 


	/*
	Declare @intClientID int
	Declare @intJobID int
	Declare @intJobRunLogID int
	Declare @intTestMode int
	Declare @intAuditMode int
	Declare @intTrackChanges int

	SET @intClientID = 22074
	SET @intJobID = 4110
	SET @intJobRunLogID = -1
	SET @intTestMode = 1
	SET @intAuditMode = 0
	SET @intTrackChanges = 0
	*/
	
	Set @varStoredProc = object_name(@@procid)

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
	  Set Job Data Config Detail ID                                                                   
	*******************************************************************/                                                                     
	SET @varLogMsg = 'Job Data Config Detail ID'                                                            
                                                          
	EXEC sp_mapGetDBRegValue @intClientID,                                                           
		   @intJobID,                                                           
		   'JobDataConfigDetailID',                           
		   @vcRegValue OUTPUT                                                          
    
	IF (@vcRegValue IS NULL OR isnumeric(@vcRegValue) = 0)                                                          
	BEGIN                                                          
	 SET @intJobDataConfigDetailID = 88                                                    
	END                                                
	ELSE                                                          
	BEGIN                                                       
	 SET @intJobDataConfigDetailID = CONVERT(int, @vcRegValue)                                              
	END     



	
	/******************************************************************
	Create Coverage record for all rows in DataIOGeneric
	*******************************************************************/
	
	Set @varLogMsg = 'Create Coverage - for EEs in DataIOGeneric'



CREATE TABLE #DataIOTCSCoverage 
(
	[mapRecordID] [bigint] IDENTITY(1,1) NOT NULL primary key,
	[mapJobID] [int] NOT NULL,
	[mapJobRunLogID] [int] NOT NULL,
	[mapDirectionFlag] [int] NOT NULL,
	[mapSystemID] [int] NOT NULL,
	[mapClientID] [int] NOT NULL,
	--[mapRecordType] [varchar](10) NULL,
	--[mapActionCode] [varchar](10) NULL,
	--[mapErrorCode] [int] NULL,
	[RecordType] [varchar](10) NULL,
	[CustomerNumber] [varchar](25) NULL,
	[EmployeeID] [varchar](25) NULL,
	[Product] [varchar](25) NULL,
	[Policy] [varchar](50) NULL,
	[Division] [varchar](50) NULL,
	[PolicyEligibilityGroupClass] [varchar](50) NULL,
	[Choice] [varchar](50) NULL,
	[EffectiveDateofEmployeeCoverage] [varchar](50) NULL,
	[CoverageTerminationDate] [varchar](50) NULL,
	[Earnings] [varchar](50) NULL,
	[EarningsDecimal] decimal(15,2) NULL,
	[EarningsPeriod] [varchar](25) NULL,
	[EmployeePostTaxContribution] [varchar](15) NULL,
	[YearsOfService] decimal(4,2) NULL,
	[EmployeeBenefitAmount] [varchar](25) NULL,
	[SpouseIndicator] [varchar](50) NULL

)

	INSERT INTO #DataIOTCSCoverage
			   ([mapJobID]
			   ,[mapJobRunLogID]
			   ,[mapDirectionFlag]
			   ,[mapSystemID]
			   ,[mapClientID]
			   --,[mapRecordType]
			   --,[mapActionCode]
			   --,[mapErrorCode]
			   ,[RecordType]
			   ,[CustomerNumber]
			   ,[EmployeeID]
			   ,[Product]
			   ,[Policy]
			   ,[Division]
			   ,[PolicyEligibilityGroupClass]
			   ,[Choice]
			   ,[EffectiveDateofEmployeeCoverage]
			   ,[CoverageTerminationDate]
			   ,[Earnings]
			   ,[EarningsDecimal]
			   ,[EarningsPeriod]
			   ,[EmployeePostTaxContribution]
			   ,[EmployeeBenefitAmount]
			   ,[SpouseIndicator]
			   )
	Select Distinct
		@intJobID,
		@intJobRunLogID,
		0,
		@intSystemID ,
		@intClientID ,
		'03',
		'330949578',								-- CustomerNumber
		Generic1.Field1, 							-- EmployeeID
		Generic1.Field7,							-- Coverage Type
		Generic1.Field8,							-- Policy
		Generic1.Field9,							-- Division
		Generic1.Field10,							-- Policy Eligibility Group
		Generic1.Field11,							-- Choice
		convert(varchar(10),convert(datetime,Generic1.Field12),101),							-- Effective Date
		Generic1.Field13,							-- Coverage Termination Date
		Generic1.Field14,							-- Earnings
		convert(decimal(15,2),Generic1.Field14),	-- EarningsDecimal
		Generic1.Field15,							-- EarningsPeriod
		Generic1.Field16,							-- Employee Post Tax Contribution
		Generic1.Field17,							-- Employee Benefit Amount
		Generic1.Field18							-- Spouse Indicator
	From DataIOGeneric Generic1
	WHERE Generic1.mapJobID = @intJobID
		AND Generic1.mapDirectionFlag = 1
		and Generic1.Field1 != 'Payrollassignedid'
		and Generic1.Field1 != 'Employee ID'




	update #DataIOTCSCoverage
	set EarningsDecimal = EarningsDecimal / 52 / 100
		,EarningsPeriod = 'WK'
	where Product in ('0031', '0469')

	update #DataIOTCSCoverage
	set EarningsDecimal = EarningsDecimal / 12 / 100
		,EarningsPeriod = 'MO'
	where Product in ('0015','0038')

	update #DataIOTCSCoverage
	set EarningsDecimal = 0
		,EarningsPeriod = 'WK'
	where Product in ('0822')

	update #DataIOTCSCoverage
	set EarningsDecimal = convert(decimal(15,0),EarningsDecimal * 100)

	update #DataIOTCSCoverage
	set YearsOfService = DATEDIFF(dd, convert(datetime,DataIOTCSDemo.HireDate), @dteRunDate)/365.0
	from DataIOTCSDemo
	where dbo.DataIOTCSDemo.mapJobID = @intJobID
	and dbo.DataIOTCSDemo.EmployeeID = #DataIOTCSCoverage.EmployeeID
	and DataIOTCSDemo.HireDate is not null
	
	/*  remap the Country code for any employees 02 individual record that has PR in their state of residence field to be PR */
	
	update dbo.DataIOTCSDemo
	set CountryCode = 'PR'
	where mapJobID = @intJobID
	and mapDirectionFlag = 0
	and WorkStateProvince = 'PR'

	/* reformat the Postal code for any employees on the 02 individual record that have CA in their country code to remove a space, kindred is sending  */

	update dbo.DataIOTCSDemo
	set PostalCode = REPLACE(PostalCode, ' ','')
	where mapJobID = @intJobID
	and mapDirectionFlag = 0
	and CountryCode = 'CA'


create table #JobDataConfigData
(
	[Field1] [varchar](255) NULL,
	[Field2] [varchar](255) NULL,
	[Field3] [varchar](255) NULL,
	[Field4] [varchar](255) NULL,
	[Field5] [varchar](255) NULL,
	[Field6] [varchar](255) NULL
)
insert into #JobDataConfigData
select Field1,
	Field2,
	Field3,
	Field4,
	Field5,
	Field6
from dbo.mapJobDataConfig jdc
where jdc.mapJobID = @intJobID
and jdc.mapJobDataConfigDetailID = @intJobDataConfigDetailID


	/* Identify those employee id's that are Physical & Occupational Rehab Therapy employees (Physical) */

	create table #PhysicalEmployees
	(
		EmployeeID varchar(25)
	)

	insert into #PhysicalEmployees
	SELECT distinct EmployeeID 
	FROM DataIOTCSFMLA2 
	WHERE [mapJobID] = @intJobID 
		AND		[mapErrorCode] IS NULL
		AND		[mapDirectionFlag] = 0 
		and ReportingGroup in ( '070010', '070011', '070012')


	update #DataIOTCSCoverage
	set PolicyEligibilityGroupClass = #JobDataConfigData.Field6
	from #DataIOTCSCoverage
		join #JobDataConfigData
			on #DataIOTCSCoverage.Policy = #JobDataConfigData.Field1
				and #DataIOTCSCoverage.Product = #JobDataConfigData.Field2
				and #DataIOTCSCoverage.PolicyEligibilityGroupClass = #JobDataConfigData.Field3
				and #DataIOTCSCoverage.YearsOfService >= #JobDataConfigData.Field4
				and #DataIOTCSCoverage.YearsOfService < #JobDataConfigData.Field5
		
	where not exists (select *
						from #PhysicalEmployees
						where #DataIOTCSCoverage.EmployeeID = #PhysicalEmployees.EmployeeID)

	
	
	/* For all employees with a Work State of NY we need to create an 03 coverage record as follows */

	INSERT INTO #DataIOTCSCoverage
			   ([mapJobID]
			   ,[mapJobRunLogID]
			   ,[mapDirectionFlag]
			   ,[mapSystemID]
			   ,[mapClientID]
			   --,[mapRecordType]
			   --,[mapActionCode]
			   --,[mapErrorCode]
			   ,[RecordType]
			   ,[CustomerNumber]
			   ,[EmployeeID]
			   ,[Product]
			   ,[Policy]
			   ,[Division]
			   ,[PolicyEligibilityGroupClass]
			   ,[Choice]
			   ,[EffectiveDateofEmployeeCoverage]
			   ,[CoverageTerminationDate]
			   ,[Earnings]
			   ,[EarningsDecimal]
			   ,[EarningsPeriod]
			   ,[EmployeePostTaxContribution]
			   )
	Select Distinct
		@intJobID,
		@intJobRunLogID,
		0,
		@intSystemID ,
		@intClientID ,
		'03',
		'330949578',													-- CustomerNumber
		Demo.EmployeeID, 												-- EmployeeID
		'0008',															-- Coverage Type
		'00402543',														-- Policy
		'0001',															-- Division
		'001',															-- Policy Eligibility Group
		'01',															-- Choice
		convert(varchar(10),
			convert(datetime,
				case
					when convert(datetime,Demo.HireDate) >= '20160101'
						then Demo.HireDate
					else
						'20160101'
				end),101),													-- Effective Date
		Demo.EmploymentTerminationDate,									-- Coverage Termination Date
		'000000100',													-- Earnings
		1,																-- Earnings Decimal
		'WK',															-- EarningsPeriod
		'000000'														-- Employee Post Tax Contribution
	From DataIOTCSDemo Demo
	WHERE Demo.mapJobID = @intJobID
		AND Demo.mapDirectionFlag = 1
		and Demo.WorkStateProvince = 'NY'
	and not exists (select *
						from #PhysicalEmployees
						where Demo.EmployeeID = #PhysicalEmployees.EmployeeID)


			

	INSERT INTO [dbo].[DataIOTCSCoverage]
			   ([mapDataChangeDate]
			   ,[mapJobID]
			   ,[mapJobRunLogID]
			   ,[mapDirectionFlag]
			   ,[mapSystemID]
			   ,[mapClientID]
			   --,[mapRecordType]
			   --,[mapActionCode]
			   --,[mapErrorCode]
			   ,[RecordType]
			   ,[CustomerNumber]
			   ,[EmployeeID]
			   ,[Product]
			   ,[Policy]
			   ,[Division]
			   ,[PolicyEligibilityGroupClass]
			   ,[Choice]
			   ,[EffectiveDateofEmployeeCoverage]
			   ,[CoverageTerminationDate]
			   ,[Earnings]
			   ,[EarningsPeriod]
			   ,[EmployeePostTaxContribution]
			   ,[EmployeeBenefitAmount]
			   ,[SpouseIndicator]
			   )



	Select Distinct
		getdate(),
		@intJobID,
		@intJobRunLogID,
		0,
		@intSystemID ,
		@intClientID ,
		'03',
		'330949578',						
		EmployeeID, 					
		Product,					
		Policy,					
		Division,						
		PolicyEligibilityGroupClass,	
		Choice,							
		EffectiveDateofEmployeeCoverage,
		CoverageTerminationDate,		
		right('00000000' + convert(varchar(8),convert(int,EarningsDecimal)),8),	-- Earnings
		EarningsPeriod,															
		EmployeePostTaxContribution,												
		EmployeeBenefitAmount,
		SpouseIndicator
	From #DataIOTCSCoverage
		
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

	/* Update the header and trailer DataIOTCS tables and set the mapRecordType = 'Kindred' */
	
	update 	DataIOTCSHeader
	set mapRecordType = 'Kindred'
		,ProcessDateTime = CONVERT(varchar(26), CURRENT_TIMESTAMP, 121) + '000' 
	where mapJobID = @intJobID
	and mapErrorCode is null
	and mapDirectionFlag = 0 

	update 	DataIOTCSTrailer
	set mapRecordType = 'Kindred'
	where mapJobID = @intJobID
	and mapErrorCode is null
	and mapDirectionFlag = 0 

	/* Create a record for the Physical mapRecordType */
	INSERT INTO [dbo].[DataIOTCSHeader]
			   ([mapDataChangeDate]
			   ,[mapJobID]
			   ,[mapJobRunLogID]
			   ,[mapDirectionFlag]
			   ,[mapSystemID]
			   ,[mapClientID]
			   ,[mapRecordType]
			   ,[mapActionCode]
			   ,[mapErrorCode]
			   ,[RecordType]
			   ,[ProcessDateTime]
			   ,[CustomerNumber]
			   ,[CustomerName]
			   ,[EnrollmentType])

	select GetDate() ,
		mapJobID ,
		mapJobRunLogID ,
		mapDirectionFlag ,
		mapSystemID ,
		mapClientID ,
		'Physical' ,
		mapActionCode ,
		mapErrorCode ,
		RecordType ,
		ProcessDateTime ,
		'330950267' ,
		'Physical & Occupational Rehab Therapy' ,
		EnrollmentType
	from dbo.DataIOTCSHeader
	where mapJobID = @intJobID
	and mapErrorCode is null
	and mapDirectionFlag = 0 

	/* Create a record for the Physical mapRecordType */

	INSERT INTO [dbo].[DataIOTCSTrailer]
			   ([mapDataChangeDate]
			   ,[mapJobID]
			   ,[mapJobRunLogID]
			   ,[mapDirectionFlag]
			   ,[mapSystemID]
			   ,[mapClientID]
			   ,[mapRecordType]
			   ,[mapActionCode]
			   ,[mapErrorCode]
			   ,[RecordType]
			   ,[CustomerNumber])
	select GetDate() ,
		mapJobID ,
		mapJobRunLogID ,
		mapDirectionFlag ,
		mapSystemID ,
		mapClientID ,
		'Physical' ,
		mapActionCode ,
		mapErrorCode ,
		RecordType ,
		'330950267' 

	from dbo.DataIOTCSTrailer
		where mapJobID = @intJobID
		and mapErrorCode is null
		and mapDirectionFlag = 0 

	/* Update each of the other DataIOTCS tables and set the mapRecordType = 'Kindred' */



	update DataIOTCSDemo
	set mapRecordType = 'Kindred'
	where [mapJobID] = @intJobID 
		AND		[mapErrorCode] IS NULL
		AND		[mapDirectionFlag] = 0 

	update DataIOTCSCoverage
	set mapRecordType = 'Kindred'
	where [mapJobID] = @intJobID 
		AND		[mapErrorCode] IS NULL
		AND		[mapDirectionFlag] = 0 

	update DataIOTCSDeduction
	set mapRecordType = 'Kindred'
	where [mapJobID] = @intJobID 
		AND		[mapErrorCode] IS NULL
		AND		[mapDirectionFlag] = 0 

	update DataIOTCSFMLA1
	set mapRecordType = 'Kindred'
	where [mapJobID] = @intJobID 
		AND		[mapErrorCode] IS NULL
		AND		[mapDirectionFlag] = 0 

	update DataIOTCSFMLA2
	set mapRecordType = 'Kindred'
	where [mapJobID] = @intJobID 
		AND		[mapErrorCode] IS NULL
		AND		[mapDirectionFlag] = 0 







	/* Update each of the DataIOTCS tables and set the mapRecordType = 'Physical' for those employee id's that
	were identified above as 'physical' employees */



	update DataIOTCSDemo
	set mapRecordType = 'Physical'
		,CustomerNumber = '330950267'
	from #PhysicalEmployees p
	where DataIOTCSDemo.EmployeeID = p.EmployeeID
		and		[mapJobID] = @intJobID 
		AND		[mapErrorCode] IS NULL
		AND		[mapDirectionFlag] = 0 


	update DataIOTCSCoverage
	set mapRecordType = 'Physical'
		,CustomerNumber = '330950267'
	from #PhysicalEmployees p
	where DataIOTCSCoverage.EmployeeID = p.EmployeeID
		and		[mapJobID] = @intJobID 
		AND		[mapErrorCode] IS NULL
		AND		[mapDirectionFlag] = 0 


	update DataIOTCSDeduction
	set mapRecordType = 'Physical'
		,CustomerNumber = '330950267'
	from #PhysicalEmployees p
	where DataIOTCSDeduction.EmployeeID = p.EmployeeID
		and		[mapJobID] = @intJobID 
		AND		[mapErrorCode] IS NULL
		AND		[mapDirectionFlag] = 0 


	update DataIOTCSFMLA1
	set mapRecordType = 'Physical'
		,CustomerNumber = '330950267'
	from #PhysicalEmployees p
	where DataIOTCSFMLA1.EmployeeID = p.EmployeeID
		and		[mapJobID] = @intJobID 
		AND		[mapErrorCode] IS NULL
		AND		[mapDirectionFlag] = 0 


	update DataIOTCSFMLA2
	set mapRecordType = 'Physical'
		,CustomerNumber = '330950267'
	from #PhysicalEmployees p
	where DataIOTCSFMLA2.EmployeeID = p.EmployeeID
		and		[mapJobID] = @intJobID 
		AND		[mapErrorCode] IS NULL
		AND		[mapDirectionFlag] = 0 



	/******************************************************************
	Update Trailer Counts
	*******************************************************************/
	SET @varLogMsg = 'Update Kindred Trailer Counts'                                                                       
	                                                                      

	SET @varLogMsg = 'Get Record Counts'   
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 

	SET @varLogMsg = 'Get Demo Record Counts'  

	SELECT @intTotalIndividualBasicDataRecords = COUNT(*)
	FROM DataIOTCSDemo
	WHERE mapJobID = @intJobID
		AND mapDirectionFlag = 0
		AND mapErrorCode IS NULL
		and mapRecordType = 'Kindred'

	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 	

	SET @varLogMsg = 'Get Coverage Record Counts'  

	SELECT @intTotalCoverageRecords = COUNT(*)
	FROM DataIOTCSCoverage
	WHERE mapJobID = @intJobID
		AND mapDirectionFlag = 0
		AND mapErrorCode IS NULL
		and mapRecordType = 'Kindred'

	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 	

	SET @varLogMsg = 'Get Deduction Record Counts'  

	SELECT @intTotalPaymentDeductionRecords = COUNT(*)
	FROM DataIOTCSDeduction
	WHERE mapJobID = @intJobID
		AND mapDirectionFlag = 0
		AND mapErrorCode IS NULL
		and mapRecordType = 'Kindred'

	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 	

	SET @varLogMsg = 'Get FMLA1 Record Counts'  

	SELECT @intTotalFMLA1DataRecords = COUNT(*)
	FROM DataIOTCSFMLA1
	WHERE mapJobID = @intJobID
		AND mapDirectionFlag = 0
		AND mapErrorCode IS NULL
		and mapRecordType = 'Kindred'

	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 

	SET @varLogMsg = 'Get FMLA2 Record Counts'  

	SELECT @intTotalFMLA2DataRecords = COUNT(*)
	FROM DataIOTCSFMLA2
	WHERE mapJobID = @intJobID
		AND mapDirectionFlag = 0
		AND mapErrorCode IS NULL
		and mapRecordType = 'Kindred'

	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 

	/*****************************************************************************          
	 Insert Kindred Trailer Record Counts
	******************************************************************************/           

	SET @varLogMsg = 'Insert Trailer Record Counts'   

	UPDATE DOTR
	SET TotalIndividualBasicDataRecords = REPLACE(STR(@intTotalIndividualBasicDataRecords, 9), ' ', '0'),
		TotalCoverageRecords = REPLACE(STR(@intTotalCoverageRecords, 10), ' ', '0'),
		TotalPaymentDeductionRecords = REPLACE(STR(@intTotalPaymentDeductionRecords, 9), ' ', '0'),
		TotalFMLA1DataRecords = REPLACE(STR(@intTotalFMLA1DataRecords, 9), ' ', '0'),
		TotalFMLA2DataRecords = REPLACE(STR(@intTotalFMLA2DataRecords, 9), ' ', '0')	
	FROM DataIOTCSTrailer DOTR
	WHERE DOTR.mapJobID = @intJobID
		AND mapDirectionFlag = 0
		and mapRecordType = 'Kindred'

	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 	



	SET @varLogMsg = 'Update Physical Trailer Counts'                                                                       
	                                                                      

	SET @varLogMsg = 'Get Record Counts'   
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 

	SET @varLogMsg = 'Get Demo Record Counts'  

	SELECT @intTotalIndividualBasicDataRecords = COUNT(*)
	FROM DataIOTCSDemo
	WHERE mapJobID = @intJobID
		AND mapDirectionFlag = 0
		AND mapErrorCode IS NULL
		and mapRecordType = 'Physical'

	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 	

	SET @varLogMsg = 'Get Coverage Record Counts'  

	SELECT @intTotalCoverageRecords = COUNT(*)
	FROM DataIOTCSCoverage
	WHERE mapJobID = @intJobID
		AND mapDirectionFlag = 0
		AND mapErrorCode IS NULL
		and mapRecordType = 'Physical'

	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 	

	SET @varLogMsg = 'Get Deduction Record Counts'  

	SELECT @intTotalPaymentDeductionRecords = COUNT(*)
	FROM DataIOTCSDeduction
	WHERE mapJobID = @intJobID
		AND mapDirectionFlag = 0
		AND mapErrorCode IS NULL
		and mapRecordType = 'Physical'

	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 	

	SET @varLogMsg = 'Get FMLA1 Record Counts'  

	SELECT @intTotalFMLA1DataRecords = COUNT(*)
	FROM DataIOTCSFMLA1
	WHERE mapJobID = @intJobID
		AND mapDirectionFlag = 0
		AND mapErrorCode IS NULL
		and mapRecordType = 'Physical'

	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 

	SET @varLogMsg = 'Get FMLA2 Record Counts'  

	SELECT @intTotalFMLA2DataRecords = COUNT(*)
	FROM DataIOTCSFMLA2
	WHERE mapJobID = @intJobID
		AND mapDirectionFlag = 0
		AND mapErrorCode IS NULL
		and mapRecordType = 'Physical'

	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 

	/*****************************************************************************          
	 Insert Physical Trailer Record Counts
	******************************************************************************/           

	SET @varLogMsg = 'Insert Physical Trailer Record Counts'   

	UPDATE DOTR
	SET TotalIndividualBasicDataRecords = REPLACE(STR(@intTotalIndividualBasicDataRecords, 9), ' ', '0'),
		TotalCoverageRecords = REPLACE(STR(@intTotalCoverageRecords, 10), ' ', '0'),
		TotalPaymentDeductionRecords = REPLACE(STR(@intTotalPaymentDeductionRecords, 9), ' ', '0'),
		TotalFMLA1DataRecords = REPLACE(STR(@intTotalFMLA1DataRecords, 9), ' ', '0'),
		TotalFMLA2DataRecords = REPLACE(STR(@intTotalFMLA2DataRecords, 9), ' ', '0')	
	FROM DataIOTCSTrailer DOTR
	WHERE DOTR.mapJobID = @intJobID
		AND mapDirectionFlag = 0
		and mapRecordType = 'Physical'

	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 	



       
	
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
