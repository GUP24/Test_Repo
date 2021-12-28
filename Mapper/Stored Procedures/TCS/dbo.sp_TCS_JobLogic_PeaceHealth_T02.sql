Create Procedure stage.sp_TCS_JobLogic_PeaceHealth_T02 (
	@intClientID as int,
	@intJobID as int,
	@intSystemID as int,
	@intJobRunLogID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int)

As Begin

	/******************************************************************
	Purpose : This Proc will run job-specific logic for the TCS feed for Peace Health


	Inputs : ClientID
	JobID:	5552
	TestMode
	AuditMode
	TrackChanges

	Returns : None

	Authors : Gopala			6/05/2019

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

	SET @intClientID = 22129
	SET @intJobID = 5250
	SET @intJobRunLogID = -1
	SET @intTestMode = 1
	SET @intAuditMode = 0
	SET @intTrackChanges = 0
	*/
	
	Set @varStoredProc = 'sp_TCS_JobLogic_PeaceHealth_T02'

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

		declare @ErrorRowCount int

		select @ErrorRowCount = count(*)
		from DataIOGeneric
		where mapJobID = @intJobID
		and Field1 not like '%direct%'
		and (isnumeric(Field5) = 0
			or (isnumeric(Field1) = 0 and Field1 != '#N/A')
			or isnumeric(Field2) = 0)

		if @ErrorRowCount > 0
		begin;
			--raiserror('There is non-numeric values in Field1, Field2 or Field5',16,1);
			select @intError = 10
			select @varLogMsg = 'There is non-numeric values in Field1, Field2 or Field5';
			throw 51000, 'There is non-numeric values in Field1, Field2 or Field5', 1;
		end
	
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
			'PeaceHealth',
			'1')

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

	/********************************************************************************************
	Dynamic Mapping: DataOutTCSDemoCoverage
	********************************************************************************************/
		Set @varLogMsg = 'delete duplicate coverage record'

		delete g
		from DataIOGeneric_1 g
				     INNER JOIN DataIOGeneric_1 g1 
							ON  g1.mapJobID = g.mapJobID
							AND g1.mapClientID = g.mapClientID
							AND g1.field4 = g.field4
							AND g1.field43 = g.field43
							AND g1.field44 = g.field44
							AND g1.field47 = '2'
			where g.mapjobid = @intJobID
			and g.field47 = '1'
			and g.field46 IS NOT NULL

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

	/********************************************************************************************
	Dynamic Mapping: DataOutTCSDemoCoverage
	********************************************************************************************/
		Set @varLogMsg = 'Create Demographic record'

		 
		INSERT INTO DataIOTCSDemo
		(
			 mapDataChangeDate
			,mapJobID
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
			,Occupation
			,HireDate
			,EmploymentTerminationDate
			,EmploymentStatus
			,WeeklyScheduledWorkHours
			,DateofLastSalaryChange
			,AccommodatesRestrictions
			,SickPayHours
			,EmployeeTaxpayerID
			,OriginalHireDate
		)
		
		SELECT DISTINCT 
			 getdate()
			,@intJobID
			,@intJobRunLogID
			,0
			,@intSystemID
			,@intClientID
			,'02'					-- RecordType
			,me.SourceExternalID			-- CustomerNumber
			,C.Field4				-- EmployeeID
			,'EEID '				-- EmployeeIDType
			,UPPER(Field6)				-- EmployeeFirstName
			,UPPER(Field7)				-- EmployeeMiddleName
			,Upper(Field8)				-- EmployeeLastName
			,C.Field9				-- StreetAddress1
			,C.Field10				-- StreetAddress2
			,NULL					-- StreetAddress3
			,C.Field11				-- City
			,C.Field12				-- ResidenceStateProvince
			,CASE WHEN LEN(C.Field13) < 5 THEN RIGHT('00000' + C.Field13,5) ELSE C.Field13 END	-- PostalCode
			,CASE 					-- CountryCode
				WHEN C.Field14 LIKE 'US%' THEN 'US' ELSE C.Field14
			 END
			,C.Field15				-- WorkStateProvince
			,	RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field16) AS varchar(2)),2) + '/' + 
				RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field16) AS varchar(2)),2) + '/' +
				RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field16) AS varchar(4)),4)
			--,C.Field15				-- DateofBirth
			,C.Field17				-- Gender
			,'UNK'					-- MaritalStatus
			,C.Field19				-- Occupation
			,	RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field20) AS varchar(2)),2) + '/' + 
				RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field20) AS varchar(2)),2) + '/' +
				RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field20) AS varchar(4)),4)
			--,C.Field18				-- HireDate
			,	RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field22) AS varchar(2)),2) + '/' + 
				RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field22) AS varchar(2)),2) + '/' +
				RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field22) AS varchar(4)),4)
			--,C.Field20				-- EmploymentTerminationDate
			,		
			Case
				WHEN C.Field23 = 'A' THEN 'ACT'	ELSE C.Field23		-- EmploymentStatus
			END		
			,Case
		When Field24 IS NULL THEN '00000'
		When Field24 not like '%.%' Then Right('00000' + Field24 + '00',5)
		Else Right(Replace('00000' + Field24,'.',''),5)
		END						-- WeeklyScheduledWorkHours
			,	RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field41) AS varchar(2)),2) + '/' + 
				RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field41) AS varchar(2)),2) + '/' +
				RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field41) AS varchar(4)),4)
			--,C.Field26				-- DateofLastSalaryChange
			,'Y'					-- AccommodatesRestrictions
			,Right(Replace('000000' + (C.Field25),'.',''),6)	-- SickPayHours
			,Replace(Field3,'-','')			-- EmployeeTaxpayerID
			,	RIGHT(REPLICATE('0', 2) + CAST(DATEPART(MONTH, C.Field21) AS varchar(2)),2) + '/' + 
				RIGHT(REPLICATE('0', 2) + CAST(DATEPART(DAY, C.Field21) AS varchar(2)),2) + '/' +
				RIGHT(REPLICATE('0', 2) + CAST(DATEPART(YEAR, C.Field21) AS varchar(4)),4)
			--,C.Field19				-- OriginalHireDate
		From DataIOGeneric_1 C INNER JOIN mapEmployers me
			ON me.mapEmployersID = C.mapClientID
		Where MapJobID = @intJobID
		AND   C.Field1 <> 'Partner Case Id'
		AND   C.Field43 IS NULL
		AND   C.Field39 NOT IN ('000998')           -- = '1'   -- PeaceHealth only

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 


	/******************************************************************
	Create Coverage records
	******************************************************************/
			
	Set @varLogMsg = 'Create Coverage records'
		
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
		me.SourceExternalID,						-- CustomerNumber
		C.Field4,							-- EmployeeID
		Right('000' + C.Field43,4),					-- Product,
 		Right('000' + C.Field44,8),					-- Policy,
		'0999',							-- Division
		Right('00' + C.Field46,3),					-- PolicyEligibilityGroupClass,
		Right('0' + C.Field47,2),					-- Choice,
		C.Field48,							-- EffectiveDateofEmployeeCoverage,
		C.Field49,							-- CoverageTerminationDate,
		Right(Replace('000000' + (C.Field50),'.',''),8),		-- Earnings,
		C.Field51,							-- EarningsPeriod,
		Right(Replace('000000' + (C.Field52) + '0','.',''),6)		-- EmployeePostTaxContribution,
		From DataIOGeneric_1 C INNER JOIN mapEmployers me
			ON me.mapEmployersID = C.mapClientID
		Where MapJobID = @intJobID
			And   C.Field1 <> 'Partner Case Id'
			AND   C.Field43 IS NOT NULL
			AND   C.Field39 NOT IN ('000998')           -- = '1'   -- PeaceHealth only
--			AND   C.Field39 = '1'   -- PeaceHealth only
--			AND   C.Field46 = '2'

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

	/********************************************************************************************
	Dynamic Mapping: DataOutTCSDemo
	********************************************************************************************/
	Set @varLogMsg = 'Update Demo record - Run 1'

	UPDATE c
	SET SickPayHours = Right(Replace('000000' + (cast(cast(g.Field25 as decimal(6,2)) as varchar(10))),'.',''),6)
	FROM DataIOTCSDemo c
		     INNER JOIN DataIOGeneric_1 g 
					ON  g.mapJobID = c.mapJobID
					AND g.mapClientID = c.mapClientID
					AND g.Field4 = c.EmployeeID
					AND g.Field43 IS NOT NULL
					and g.field25 <> '00000000'
	where c.mapJobID = @intJobID
	And c.mapErrorCode IS NULL

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 


	/********************************************************************************************
	Dynamic Mapping: DataOutTCSCoverage
	********************************************************************************************/

	Set @varLogMsg = 'Delete Duplicate Coverage records'

	DELETE c
	FROM DataIOTCSCoverage c
		     INNER JOIN DataIOTCSCoverage c1 
					ON  c1.mapJobID = c.mapJobID
					AND c1.mapClientID = c.mapClientID
					AND c1.EmployeeID = c.EmployeeID
					AND c1.Product = c.Product
					AND c1.Choice = '02'
	where c.mapJobID = @intJobID
    	AND c.Choice = '01'

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

	/********************************************************************************************
	Dynamic Mapping: DataOutTCSCoverage
	********************************************************************************************/
	Set @varLogMsg = 'Update Coverage record - Run 1'

	UPDATE c
	SET Division = j.Field2
	FROM DataIOTCSCoverage c
		     INNER JOIN DataIOGeneric_1 g 
					ON	g.mapJobID = c.mapJobID
					AND g.mapClientID = c.mapClientID
					AND g.Field4 = c.EmployeeID
				 INNER JOIN mapJobDataConfig j
					ON	j.mapJobID = g.mapJobID
					ANd j.mapJobDataConfigDetailID = 256
					AND j.Field1 = g.Field39
	where c.mapJobID = @intJobID
	And c.mapErrorCode IS NULL

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

	/********************************************************************************************
	Dynamic Mapping: DataOutTCSCoverage
	********************************************************************************************/
	Set @varLogMsg = 'Update Coverage record - run 2'

	UPDATE c
	SET Division = 
		CASE 
			WHEN Policy = '00473941' THEN '0998'
			WHEN Product = '0015' AND Policy = '00473876' AND PolicyEligibilityGroupClass IN ('004','005') THEN '0998'
			ELSE Division
		END
	FROM DataIOTCSCoverage c
	where c.mapJobID = @intJobID
	And c.mapErrorCode IS NULL
	
	UPDATE c
	SET EmployeePostTaxContribution = '100000'
	FROM DataIOTCSCoverage c
	where c.mapJobID = @intJobID
	AND c.Product = '0192'
	And c.mapErrorCode IS NULL

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

	/********************************************************************************************
	Dynamic Mapping: DataOutTCSFMLA1
	********************************************************************************************/
		Set @varLogMsg = 'Create FMLA1 record'
	 
	INSERT INTO DataIOTCSFMLA1
	(
		 mapDataChangeDate
		,mapJobID
		,mapJobRunLogID
		,mapDirectionFlag
		,mapSystemID
		,mapClientID
		,RecordType
		,CustomerNumber
		,EmployeeID
		,EmployeeHomePhone
--		,EmployeeWorkEmail
		,EmployeeWorkMailStreetAddress1
--		,EmployeeWorkMailStreetAddress2
	)
	 
	SELECT DISTINCT 
		 getdate()
		,@intJobID
		,@intJobRunLogID
		,0
		,@intSystemID
		,@intClientID
		,'05'
		,me.SourceExternalID			-- CustomerNumber
		,C.Field4				-- EmployeeID
		,C.Field26				-- EmployeeHomePhone
--		,C.Field31				-- EmployeeWorkEmail
		,C.Field24				-- EmployeeWorkMailStreetAddress1
--		,C.field31				-- EmployeeWorkMailStreetAddress1
	From DataIOGeneric_1 C INNER JOIN mapEmployers me
		ON me.mapEmployersID = C.mapClientID
	Where MapJobID = @intJobID
		And   C.Field1 <> 'Partner Case Id'
		AND   C.Field43 IS NULL
		AND   C.Field39 NOT IN ('000998')           -- = '1'   -- PeaceHealth only
--		AND   C.Field39 = '1'   -- PeaceHealth only


	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

	/********************************************************************************************
	Dynamic Mapping: DataOutTCSFMLA2
	********************************************************************************************/
		Set @varLogMsg = 'Create FMLA2 record'

		INSERT INTO DataIOTCSFMLA2
		(
			 mapDataChangeDate
			,mapJobID
			,mapJobRunLogID
			,mapDirectionFlag
			,mapSystemID
			,mapClientID
			,RecordType
			,CustomerNumber
			,EmployeeID
			,EmployeeWorkCity
			,ManagerFirstName
			,ManagerLastName
			,ManagerEmail
			,HoursWorkedInPast12Months
			,SalaryorHourlyWageIndicator
			,WorkOnSunday
			,WorkOnMonday
			,WorkOnTuesday
			,WorkOnWednesday
			,WorkOnThursday
			,WorkOnFriday
			,WorkOnSaturday
			,DoDaysOffChangeDuringLeave
			,EmployeeJobTitle
			,OfficeName
			,ReportingGroup
			,EmployeeWorkMailStreetAddress3
		)
		
		SELECT DISTINCT 
		 getdate()
		,@intJobID
		,@intJobRunLogID
		,0
		,@intSystemID
		,@intClientID
		,'06'
		,me.SourceExternalID								--CustomerNumber
		,C.Field4									--EmployeeID
		,C.field31									--EmployeeWorkCity
		,C.Field27									--ManagerFirstName
		,C.Field28									--ManagerLastName
		,C.Field29									--ManagerEmail
		,Case										--HoursWorkedInPast12Months
		When Field32 is NULL THEN '000000'
		When Field32 not like '%.%' Then Right('000000' + Field32 + '00',6)
		When Right(Field32,2)LIKE '%.%' Then Right(Replace('000000' + Field32 + '0','.',''),6)
		Else Right(Replace('000000' + Field32,'.',''),6)
		END
		,C.Field42									--SalaryorHourlyWageIndicator	
		,'N'										--WorkOnSunday	
		,'N'										--WorkOnMonday	
		,'N'										--WorkOnTuesday	
		,'N'										--WorkOnWednesday	
		,'N'										--WorkOnThursday	
		,'N'										--WorkOnFriday	
		,'N'										--WorkOnSaturday	
		,'Y'										--DoDaysOffChangeDuringLeave	
		,C.Field19									--EmployeeJobTitle	
		,C.Field33									--OfficeName	
		,'099999'	  								--ReportingGroup	
		,C.Field36									--EmployeeWorkMailStreetAddress3

		From DataIOGeneric_1 C INNER JOIN mapEmployers me
			ON me.mapEmployersID = C.mapClientID
		Where MapJobID = @intJobID
			And   C.Field1 <> 'Partner Case Id'
			AND   C.Field43 IS NULL
			AND   C.Field39 NOT IN ('000998')           -- = '1'   -- PeaceHealth only
--			AND   C.Field39 = '1'   -- PeaceHealth only

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 


	/********************************************************************************************
	Dynamic Mapping: DataOutTCSFMLA2 Reporting Group
	********************************************************************************************/
	Set @varLogMsg = 'Update FMLA2 Reporting Group'

	UPDATE c
	SET ReportingGroup = j.Field3
	FROM DataIOTCSFMLA2 c
		     		INNER JOIN DataIOGeneric_1 g 
					ON  g.mapJobID = c.mapJobID
					AND g.mapClientID = c.mapClientID
					AND g.Field4 = c.EmployeeID
				 INNER JOIN mapJobDataConfig j
					ON  j.mapJobID = g.mapJobID
					ANd j.mapJobDataConfigDetailID = 256
					AND j.Field1 = g.Field39
	where c.mapJobID = @intJobID

	UPDATE c
	SET EmployeeWorkMailStreetAddress3 =
		CASE 
			WHEN c.EmployeeWorkMailStreetAddress3 = '#N/A' THEN NULL 
			WHEN c.EmployeeWorkMailStreetAddress3 IS NULL THEN NULL
			ELSE c.EmployeeWorkMailStreetAddress3
		END
	FROM DataIOTCSFMLA2 c
		     INNER JOIN DataIOTCSDemo d
					ON  d.mapJobID = c.mapJobID
					AND d.mapClientID = c.mapClientID
					AND d.EmployeeID = c.EmployeeID
					AND d.WorkStateProvince = 'WA'
	where c.mapJobID = @intJobID

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

	/********************************************************************************************
	Dynamic Mapping: DataOutTCSCoverage
	********************************************************************************************/

	Set @varLogMsg = 'Delete FMLA records for Div 0998'

	DELETE c
	FROM DataIOTCSFMLA1 c
		     INNER JOIN DataIOTCSCoverage c1 
					ON  c1.mapJobID = c.mapJobID
					AND c1.mapClientID = c.mapClientID
					AND c1.EmployeeID = c.EmployeeID
					AND c1.Division = '0998'
	where c.mapJobID = @intJobID

	DELETE c
	FROM DataIOTCSFMLA2 c
		     INNER JOIN DataIOTCSCoverage c1 
					ON  c1.mapJobID = c.mapJobID
					AND c1.mapClientID = c.mapClientID
					AND c1.EmployeeID = c.EmployeeID
					AND c1.Division = '0998'
	where c.mapJobID = @intJobID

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
