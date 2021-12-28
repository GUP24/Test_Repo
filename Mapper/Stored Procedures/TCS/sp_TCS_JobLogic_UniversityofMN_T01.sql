Create Procedure stage.sp_TCS_JobLogic_UniversityofMN_T01 (
	@intClientID as int,
	@intJobID as int,
	@intSystemID as int,
	@intJobRunLogID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int)

As Begin

	/******************************************************************
	Purpose : This Proc will run job-specific logic for the TCS feed for University of Minnesota

	Inputs : ClientID
	JobID:	5402
	TestMode
	AuditMode
	TrackChanges

	Returns : None

	Authors : Gopala			12/01/2017

	History : 
			INC0613616 RFarris 05/01/2018 - Adding LEFT for truncation of fields
			TASK0384398 RFarris 11/06/2019 - Correct Coverage Effective Date Logic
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

	SET @intClientID = 22129
	SET @intJobID = 5250
	SET @intJobRunLogID = -1
	SET @intTestMode = 1
	SET @intAuditMode = 0
	SET @intTrackChanges = 0
	*/
	
	Set @varStoredProc = 'sp_TCS_JobLogic_UniversityofMN_T01'

	Begin Try
	
	/*****************************************************************************
	Get Customer Number from Employer Table
	******************************************************************************/
	Set @varLogMsg = 'Get Customer Number from mapEmployers'

	Declare @CustomerNumber int
	
	Set @CustomerNumber = 
	(Select SourceExternalID From mapEmployers Where mapEmployersID = @intClientID)
	
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		
	/*****************************************************************************
	Error out Headers and create a new one
	******************************************************************************/
	Set @varLogMsg = 'Error out Headers and Create new'

	Update HDR	
		Set HDR.mapErrorCode = 99
	From DataIOTCSHeader HDR
	Where HDR.mapJobID = @intjobID
		and HDR.mapDirectionFlag = 0
		
	Insert Into DataIOTCSHeader (
		mapDataChangeDate,
		mapJobID,
		mapJobRunLogID,
		mapDirectionFlag,
		mapSystemID,
		mapClientID,
		RecordType,
		ProcessDateTime,
		CustomerNumber,
		CustomerName,
		EnrollmentType)
	Values (
		GetDate (),
		@intJobID,
		@intJobRunLogID,
		0,
		@intSystemID,
		@intClientID,
		'01',
		REPLACE((CONVERT(varchar(26), CURRENT_TIMESTAMP, 121) + '000'),' ', '-'),
		@CustomerNumber,
		'University of Minnesota',
		'1')
		
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg




	/********************************************************************************************
	Dynamic Mapping: DataOutTCSDemo
	********************************************************************************************/
	SET @varLogMsg = 'Mapping: DataOutTCSDemo'  

	/***********
	TASK0299072:
	When the EEID appears on both files, 
	we want to use the Hire Date from the "University of MinnesotaADP" file. 

	Notes: 
	Field9	-	645269 = University of MinnesotaADP 
				645272 = University of MinnesotaVOL
	***********/

	SELECT DISTINCT 
	ROW_NUMBER() OVER(PARTITION BY D.Field4 ORDER BY D.Field9 ASC) AS Row#,

	Case D.Field9
		When '645269' then '1-MinnesotaADP'
		When '645272' then '2-MinnesotaVOL'
		Else D.Field9 End as 'FileName', 

	D.Field4 as EEID,
	D.Field11 as HireDate

	into #Tmp_HireDates

	From DataIOGeneric D 
	Where MapJobID = @intJobID
	And D.Field1 = 'D' 

	INSERT INTO DataIOTCSDemo
	(
		 mapJobID
		,mapJobRunLogID
		,mapDirectionFlag
		,mapSystemID
		,mapClientID
		,RecordType
		,CustomerNumber
		,EmployeeID
		,EmployeeIDType
		,EmployeeFirstName
		,EmployeeMiddleName
		,EmployeeLastName
		,StreetAddress1
		,StreetAddress2
		,StreetAddress3
		,City
		,ResidenceStateProvince
		,PostalCode
		,CountryCode
		,WorkStateProvince
		,DateofBirth
		,Gender
		,MaritalStatus
		,HireDate
		,EmploymentStatus
		,WeeklyScheduledWorkHours
		,DateofLastSalaryChange
		,AccommodatesRestrictions
		,SickPayHours
		,EmployeeTaxpayerID
	)

	SELECT DISTINCT 
		 @intJobID
		,@IntJobRunLogID
		,0
		,@IntSystemID
		,@IntClientID
		,'02'
		,me.SourceExternalID					--CustomerNumber
		,D.Field4						--EmployeeID
		,'EEID'							--EmployeeIDType
		----INC0613616 RFarris 05/01/2018 Begin adding "LEFT" for truncation
		,LEFT(UPPER(D.Field15),50)                             --EmployeeFirstName
        ,LEFT(UPPER(D.Field16),50)                             --EmployeeMiddleName
        ,LEFT(UPPER(D.Field14),50)                             --EmployeeLastName
        ,LEFT(D.Field19,50)                                    --StreetAddress1
        ,LEFT(D.Field20,50)                                    --StreetAddress2
        ,LEFT(D.Field21,50)                                    --StreetAddress3
        ,LEFT(D.Field22,50)                                    --City
		--INC0613616 RFarris 05/01/2018 End
		,D.Field23						--ResidenceStateProvince
		,D.Field24						--PostalCode
		,'US'							--CountryCode
		,'MN'							--WorkStateProvince
		,CONVERT(varchar,CONVERT(datetime, D.Field26), 101)	--DateofBirth
		,D.Field27						--Gender
		,'UNK'							--MaritalStatus
		,
		-- CASE	
		--     WHEN SUBSTRING(D.Field11,1,4) > 1900	
		--        THEN CONVERT(varchar,CONVERT(datetime, D.Field11), 101)	--HireDate
		--	ELSE D.Field11	
		--END

		CASE	
		     WHEN SUBSTRING(THD.HireDate,1,4) > 1900	
		        THEN CONVERT(varchar,CONVERT(datetime, THD.HireDate), 101)	--HireDate
			ELSE THD.HireDate	
		END as HireDate

		,CASE 
			WHEN D.Field5 = 'Leave of Absence' THEN 'LOA'
			ELSE 'ACT'
		 END							--EmploymentStatus
		,'002000'						--WeeklyScheduledWorkHours
		,CONVERT(varchar,CONVERT(datetime, getdate()), 101)	--DateofLastSalaryChange
		,'Y'							--AccommodatesRestrictions
		,'000000'						--SickPayHours
		,D.Field10						--EmployeeTaxpayerID
	From DataIOGeneric D 
	
	INNER JOIN mapEmployers me
		ON me.mapEmployersID = D.mapClientID

	Left Join #Tmp_HireDates THD
		On THD.EEID = D.Field4
		and THD.Row# = 1

	Where D.MapJobID = @intJobID
	And D.Field1 = 'D' 
	
	Drop Table #Tmp_HireDates

	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

	/******************************************************************
	Create STD & LTD Coverage record 
	******************************************************************/
			
	Set @varLogMsg = 'Create Coverage - for EEs on University of MN - Field39'
		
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
		EmployeePostTaxContribution,
		Filler14)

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
		Generic.Field9,							-- Product,
 		'Field39',							-- Policy,
		Generic.Field32,						-- Division
		CAST(Generic.Field38 as decimal),				-- PolicyEligibilityGroupClass,
		'01',								-- Choice,
--RRF - 11/06/2019 --CONVERT(varchar,CONVERT(datetime, Generic.Field39), 101),	-- EffectiveDateofEmployeeCoverage,
		CASE WHEN CAST(Generic.field39 as date) < CAST('01/01/2018' as date) THEN '01/01/2018'
		      Else CONVERT(varchar,CONVERT(datetime, Field39), 101) END,
--RRF End
		NULL,								-- CoverageTerminationDate,
		'00000000',							-- Earnings,
		'MO ',								-- EarningsPeriod,
		NULL,								-- EmployeePostTaxContribution,
		Generic.Field9							-- Filler14,
	From DataIOGeneric Generic
		Inner Join DataIOTCSDemo Demo
			On Generic.mapJobID = Demo.mapJobID
			AND Generic.Field4 = Demo.EmployeeID

	   	WHERE Generic.mapJobID = @intJobID	
	   	And Generic.Field1 = 'D'
		AND Generic.Field39 is NOT NULL

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

	Set @varLogMsg = 'Create Coverage - for EEs on University of MN - Field43'
		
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
		EmployeePostTaxContribution,
		Filler14)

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
		Generic.Field9,							-- Product,
 		'Field43',							-- Policy,
		Generic.Field32,						-- Division
		CAST(Generic.Field42 as decimal),				-- PolicyEligibilityGroupClass,
		'01',								-- Choice,
	--rrf 11-06-2019	CONVERT(varchar,CONVERT(datetime, Generic.Field43), 101),	-- EffectiveDateofEmployeeCoverage,
	CASE WHEN CAST(Generic.field43 as date) < CAST('01/01/2018' as date) THEN '01/01/2018'
		      Else CONVERT(varchar,CONVERT(datetime, Field43), 101) END,
    --rrf end
		NULL,								-- CoverageTerminationDate,
		'00000000',							-- Earnings,
		'MO ',								-- EarningsPeriod,
		NULL,								-- EmployeePostTaxContribution,
		Generic.Field9							-- Filler14,
	From DataIOGeneric Generic
		Inner Join DataIOTCSDemo Demo
			On Generic.mapJobID = Demo.mapJobID
			AND Generic.Field4 = Demo.EmployeeID

	   	WHERE Generic.mapJobID = @intJobID	
	   	And Generic.Field1 = 'D'
		AND Generic.Field43 is NOT NULL

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

	/*****************************************************************************
	Update Coverage records with new Product and Policy
	******************************************************************************/
	Set @varLogMsg = 'Update Coverage Records with new Product and Policy'
	
	UPDATE COV 
	set		COV.Product = carSKPrdPEG.Field3,
			COV.Policy = carSKPrdPEG.Field2,
			COV.EmployeePostTaxContribution = carSKPrdPEG.Field4,
			COV.EarningsPeriod = carSKPrdPEG.Field6
	From DataIOTCSCoverage COV
		INNER JOIN mapJobDataConfig carSKPrdPEG
			On COV.mapJobID = carSKPrdPEG.mapJobID
			AND carSKPrdPEG.mapJobDataConfigDetailID = 174
			AND carSKPrdPEG.ActiveConfiguration = 1
			And carSKPrdPEG.Field1 = COV.Product
			And carSKPrdPEG.Field5 = COV.Policy
	Where COV.mapJobID = @intjobID
		and COV.mapDirectionFlag = 0
			 
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

	/*****************************************************************************
	Update Coverage records with new PolicyEligibilityGroupClass
	******************************************************************************/
	Set @varLogMsg = 'Update Coverage Records with new PolicyEligibilityGroupClass'

-- Product 0037	
	Update COV
		Set 	COV.PolicyEligibilityGroupClass = carSKPrdPEG.Field3
	From DataIOTCSCoverage COV
		INNER JOIN mapJobDataConfig carSKPrdPEG
			On COV.mapJobID = carSKPrdPEG.mapJobID
			AND carSKPrdPEG.mapJobDataConfigDetailID = 175
			AND carSKPrdPEG.ActiveConfiguration = 1
			And carSKPrdPEG.Field1 = COV.Product
			AND COV.PolicyEligibilityGroupClass = carSKPrdPEG.Field2
	Where COV.mapJobID = @intjobID
		and COV.mapDirectionFlag = 0
		and COV.Product = '0037'

-- Product 0469	/ 0038
	Update COV
		Set 	COV.PolicyEligibilityGroupClass = '001'
	From DataIOTCSCoverage COV
	Where COV.mapJobID = @intjobID
		and COV.mapDirectionFlag = 0
		and COV.Product IN ('0469', '0038')

	Update COV
		Set 	COV.PolicyEligibilityGroupClass = '002'
	From DataIOTCSCoverage COV
	Where COV.mapJobID = @intjobID
		and COV.mapDirectionFlag = 0
		and COV.Product IN ('0469', '0038') AND COV.Division = 'C2'

	Update COV
		Set 	COV.PolicyEligibilityGroupClass = '003'
	From DataIOTCSCoverage COV
	Where COV.mapJobID = @intjobID
		and COV.mapDirectionFlag = 0
		and COV.Product IN ('0469', '0038') AND COV.EmployeeID = '1074897'


-- Product 0031	
	Update COV
		Set 	COV.PolicyEligibilityGroupClass = '012'
	From DataIOTCSCoverage COV
	Where COV.mapJobID = @intjobID
		and COV.mapDirectionFlag = 0
		and COV.Product = '0031'
		
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 


	/*****************************************************************************
	Update Coverage records with Earnings for Product 0031
	******************************************************************************/
	Set @varLogMsg = 'Update Coverage Records with 0031 Earnings'
	
	Update COV
		Set 	COV.Earnings = RIGHT('000000' + LTRIM(STR((CAST(REPLACE(Field38,',','') AS decimal(6,2))* 12)/52)),6) + '00' --Earnings 
	From DataIOTCSCoverage COV
		Inner Join DataIOGeneric Generic
			On Generic.mapJobID = COV.mapJobID
			AND Generic.Field4 = COV.EmployeeID
			AND Generic.Field9 = '645272'
			AND Generic.Field38 IS NOT NULL
	Where COV.mapJobID = @intjobID
		and COV.mapDirectionFlag = 0
		and COV.Product = '0031'
			 
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 


	/*****************************************************************************
	Update Coverage records with new Division
	******************************************************************************/
	Set @varLogMsg = 'Update Coverage Records with new Division'
	
	Update COV
		Set 	COV.Division = carSKPrdPEG.Field2
	From DataIOTCSCoverage COV
		INNER JOIN mapJobDataConfig carSKPrdPEG
			On COV.mapJobID = carSKPrdPEG.mapJobID
			AND carSKPrdPEG.mapJobDataConfigDetailID = 176
			AND carSKPrdPEG.ActiveConfiguration = 1
			And carSKPrdPEG.Field1 = COV.Division
	Where COV.mapJobID = @intjobID
		and COV.mapDirectionFlag = 0
			 
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
			 
	/*****************************************************************************
	Update Coverage records with new EffectiveDateofEmployeeCoverage
	******************************************************************************/
	Set @varLogMsg = 'Update EffectiveDateofEmployeeCoverage'

--RRF - 11/06/2019	Update COV
--		Set 	COV.EffectiveDateofEmployeeCoverage = 
--						CASE WHEN CAST(COV.EffectiveDateofEmployeeCoverage as date) < CAST('01/01/2018' as date) THEN '01/01/2018' END
--	From DataIOTCSCoverage COV
--	Where COV.mapJobID = @intjobID
--		and COV.mapDirectionFlag = 0
--RRF End

	Update COV
		Set 	COV.EffectiveDateofEmployeeCoverage =  '01/01/2018'
	From DataIOTCSCoverage COV
	Where COV.mapJobID = @intjobID
		and COV.mapDirectionFlag = 0
		and COV.EffectiveDateofEmployeeCoverage IS NULL

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

	/*****************************************************************************
	Update Coverage records - Remove Filler14 value
	******************************************************************************/
	Set @varLogMsg = 'Update Coverage Records remove Filler14'

	Update COV
		Set 	Filler14 = NULL
	From DataIOTCSCoverage COV
	Where COV.mapJobID = @intjobID
		and COV.mapDirectionFlag = 0
	
	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
	
	/*****************************************************************************
	Error out Trailers and create a new one
	******************************************************************************/
	Set @varLogMsg = 'Error out Trailers and Create new'
	
	Update TRL	
		Set TRL.mapErrorCode = 99
	From DataIOTCSTrailer TRL
	Where TRL.mapJobID = @intjobID
		and TRL.mapDirectionFlag = 0
		
	Insert Into DataIOTCSTrailer (
		mapDataChangeDate,
		mapJobID,
		mapJobRunLogID,
		mapDirectionFlag,
		mapSystemID,
		mapClientID,
		RecordType,
		CustomerNumber		)
	Values (
		GetDate (),
		@intJobID,
		@intJobRunLogID,
		0,
			@intSystemID,
		@intClientID,
		'99',
		@CustomerNumber)
			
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
