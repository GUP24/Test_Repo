create Procedure stage.sp_TCS_JobLogic_KindredAtHome_T01 (
	@intClientID as int,
	@intJobID as int,
	@intSystemID as int,
	@intJobRunLogID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int)

As Begin

	/******************************************************************
	Purpose : This Proc will run job-specific logic for the TCS feed for KindredAtHome

	Inputs : ClientID
	JobID
	TestMode
	AuditMode
	TrackChanges

	Returns : None

	Authors : Larry Huse 11/10/15 QC #204665

	History : Jay Buckley 6/5/18 TASK0247148
				Copied sp_TCS_JobLogic_Kindred_T01 for start to this.
				
		  Gopala      12/18/2018 TASK0293481
		  		Added logic for Critical Illness CI
			
	Notes :

	*******************************************************************/

	Declare @intError int
	Declare @varMessage varchar(255)
	Declare @varSPName varchar(50)

	Declare @varStoredProc varchar(200)
	Declare @varLogMsg varchar(500)
	Declare @vcRegValue varchar(255)

	declare @dteRunDate datetime
	declare @CustNumber varchar(200)
	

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

	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 	
	
	/******************************************************************                                                                    
	  Get Customer Number                                                                    
	*******************************************************************/                                                                     
	SET @varLogMsg = 'Get TCS Customer Number'                                                            
                                                          
	Set @CustNumber = 
		(Select SourceExternalID from mapEmployers where mapEmployersID = @intClientID)                    

	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 	
	
	/******************************************************************                                                                    
	  Update CustomerName                                                                   
	*******************************************************************/                                                                     
	SET @varLogMsg = 'Update Cusotmer Name in Header'                                                            
	
	update dbo.DataIOTCSHeader
	set CustomerName = 'Gentiva Health Services (USA) LLC dba Kindred at Home'
	where mapJobID = @intJobID
	and mapDirectionFlag = 0
		
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 	

	/******************************************************************                                                                    
	  Update DEMO Country Code                                                                   
	*******************************************************************/                                                                     
	SET @varLogMsg = 'Update DEMO Country'                                                            
	
	update dbo.DataIOTCSDemo
	set CountryCode = 'PR'
	where mapJobID = @intJobID
	and mapDirectionFlag = 0
	and WorkStateProvince = 'PR'
	
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 	

	/******************************************************************                                                                    
	  Update DEMO PostalCode                                                                   
	*******************************************************************/                                                                     
	SET @varLogMsg = 'Update DEMO PostalCode'                                                            

	update dbo.DataIOTCSDemo
	set PostalCode = REPLACE(PostalCode, ' ','')
	where mapJobID = @intJobID
	and mapDirectionFlag = 0
	and CountryCode = 'CA'
	
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 	
	
	/******************************************************************                                                                    
	  Create Coverage for WorkStateProvince of NY                                                                   
	*******************************************************************/                                                                     
	SET @varLogMsg = 'Create NYDBL'                                                            
		
	INSERT INTO DataIOTCSCoverage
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
	---		   ,[EarningsDecimal]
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
		@CustNumber,													-- CustomerNumber
		Demo.EmployeeID, 												-- EmployeeID
		'0008',															-- Coverage Type
		'00703029',														-- Policy
		'0001',															-- Division
		'001',															-- Policy Eligibility Group
		'01',															-- Choice
		convert(varchar(10),
			convert(datetime,
				case
					when convert(datetime,Demo.HireDate) >= '20180701'
						then Demo.HireDate
					else
						'20180701'
				end),101),													-- Effective Date
		Demo.EmploymentTerminationDate,									-- Coverage Termination Date
		'000000100',													-- Earnings
	---	1,																-- Earnings Decimal
		'WK',															-- EarningsPeriod
		'000000'														-- Employee Post Tax Contribution
	From DataIOTCSDemo Demo
	WHERE Demo.mapJobID = @intJobID
		AND Demo.mapDirectionFlag = 1
		and Demo.WorkStateProvince = 'NY'
		
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 	
	
	/******************************************************************
	Create Coverage record for all rows in DataIOGeneric
	*******************************************************************/
		Set @varLogMsg = 'Create Coverage - for EEs in DataIOGeneric'
		
		INSERT INTO DataIOTCSCoverage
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
		@CustNumber,								-- CustomerNumber
		Generic1.Field1, 							-- EmployeeID
		Generic1.Field7,							-- Coverage Type
		Generic1.Field8,							-- Policy
		Generic1.Field9,							-- Division
		Generic1.Field10,							-- Policy Eligibility Group
		Generic1.Field11,							-- Choice
		convert(varchar(10),convert(datetime,Generic1.Field12),101),							-- Effective Date
		Generic1.Field13,							-- Coverage Termination Date
		Case										-- Earnings
			When Generic1.Field7 in ('0031', '0469')
				Then RIGHT('00000000'+Replace(Replace(convert(varchar(100), cast(convert(decimal(10,2),Generic1.Field14)/100/52 as money), 1),',',''),'.',''),8)
			When Generic1.Field7 in ('0822')
				Then '00000000'
			ELSE RIGHT('00000000'+Replace(Replace(convert(varchar(100), cast(convert(decimal(10,2),Generic1.Field14)/100/12 as money), 1),',',''),'.',''),8)
			End,
		Case										-- EarningsPeriod
			When Generic1.Field7 in ('0031', '0469', '0822')
				Then 'WK'
			Else
				'MO'
			END,
		Case 
			WHEN Generic1.Field7 in ('0822') THEN '100000'
			ELSE Generic1.Field16
			END,							-- Employee Post Tax Contribution
		Generic1.Field17,							-- EmployeeBenefitAmount
		Generic1.Field18							-- SpouseIndicator
	From DataIOGeneric Generic1
	WHERE Generic1.mapJobID = @intJobID
		AND Generic1.mapDirectionFlag = 1
		and Generic1.Field1 != 'Payrollassignedid'
		and Generic1.Field1 != 'Employee ID'
	
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 
	
	/******************************************************************
	Update PoliycEligibilityGroupClass
	*******************************************************************/
	Set @varLogMsg = 'Update PEG'
	
	update COV1
	set COV1.PolicyEligibilityGroupClass = jdc.Field6
	from DataIOTCSCoverage COV1
		INNER JOIN DataIOTCSDemo DEMO
			on DEMO.mapJobID = @intJobID
				and DEMO.EmployeeID = COV1.EmployeeID
		INNER JOIN mapJobDataConfig jdc
			on jdc.mapJobID = @intJobID
				and jdc.mapJobDataConfigDetailID = 204
				and jdc.ActiveConfiguration = 1
				and COV1.Product = jdc.Field2
				and COV1.PolicyEligibilityGroupClass = jdc.Field3
				and DATEDIFF(dd, convert(datetime,DEMO.HireDate), @dteRunDate)/365.0 >= jdc.Field4
				and DATEDIFF(dd, convert(datetime,DEMO.HireDate), @dteRunDate)/365.0 < jdc.Field5
	where COV1.mapJobID = @intJobID
	
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 
	
	/******************************************************************
	Update Coverage for CI product
	*******************************************************************/
	Set @varLogMsg = 'Update Coverage for CI Products'
	
	update COV1
	set COV1.Earnings = '00000000',
	    COV1.Policy = '00953024',
	    COV1.EarningsPeriod = 'WK',
	    COV1.EmployeePostTaxContribution = '100000'
	    from DataIOTCSCoverage COV1
	where COV1.mapJobID = @intJobID
	and mapdirectionflag = 0
	and Product = '0822'
	
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 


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


go
dba.stagetodbo
go
