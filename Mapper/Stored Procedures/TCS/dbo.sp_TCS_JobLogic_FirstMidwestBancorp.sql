Create Procedure stage.sp_TCS_JobLogic_FirstMidwestBancorp (
	@intClientID as int,
	@intJobID as int,
	@intSystemID as int,
	@intJobRunLogID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int)

As Begin

	/******************************************************************
	Purpose : This Proc will run job-specific logic for the TCS feed for First Midwest Bancorp


	Inputs : ClientID
	JobID:	6142
	TestMode
	AuditMode
	TrackChanges

	Returns : None

	Authors : Gopala			12/17/2018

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
	
	Set @varStoredProc = 'sp_TCS_JobLogic_FirstMidwestBancorp'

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
			'First Midwest Bancorp Inc',
			'1')

	/********************************************************************************************
	Dynamic Mapping: DataOutTCSFMLA1
	********************************************************************************************/
	Set @varLogMsg = 'Create FMLA1 record'
/*		 
	Insert Into DataIOTCSFMLA1 (
		mapDataChangeDate,
		mapJobID,
		mapJobRunLogID,
		mapDirectionFlag,
		mapSystemID,
		mapClientID,
		RecordType,
		CustomerNumber,
		EmployeeID,
		EmployeeHomePhone,
		EmployeeWorkPhone,
		EmployeeWorkPhoneExtension,
		EmployeeHomeEmail,
		EmployeeWorkEmail,
		EmployeeWorkMailStreetAddress1,
		EmployeeWorkMailStreetAddress2)

	Select Distinct
		mapDataChangeDate,
		mapJobID,
		mapJobRunLogID,
		0,
		mapSystemID,
		mapClientID,
		'05',									--RecordType,
		Demo.CustomerNumber,					--CustomerNumber
		Demo.EmployeeID,						--EmployeeID
		'9999999999',							--EmployeeHomePhone
		NULL,									--EmployeeWorkPhone,
		NULL,									--EmployeeWorkPhoneExtension,
		NULL,									--EmployeeHomeEmail,
		NULL,									--EmployeeWorkEmail,
		NULL,									--EmployeeWorkMailStreetAddress1,
		NULL                                    --EmployeeWorkMailStreetAddress2)
	From DataIOTCSDemo Demo
	WHERE	Demo.mapJobID = @intJobID
	AND	Demo.mapClientID = @intClientID
	AND 	Demo.mapDirectionFlag = 1

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

*/
	/********************************************************************************************
	Dynamic Mapping: DataOutTCSFMLA2
	********************************************************************************************/
		Set @varLogMsg = 'Create FMLA2 record'
/*	 
	Insert Into DataIOTCSFMLA2 (
		mapDataChangeDate,
		mapJobID,
		mapJobRunLogID,
		mapDirectionFlag,
		mapSystemID,
		mapClientID,
		RecordType,
		CustomerNumber,
		EmployeeID,
		EmployeeWorkMailStreetAddress3,
		EmployeeWorkCity,
		EmployeeWorkPostalCode,
		ManagerFirstName,
		ManagerMiddleName,
		ManagerLastName,
		ManagerEmail,
		ManagerPhone,
		HoursWorkedInPast12Months,
		SalaryorHourlyWageIndicator,
		WorkOnSunday,
		WorkOnMonday,
		WorkOnTuesday,
		WorkOnWednesday,
		WorkOnThursday,
		WorkOnFriday,
		WorkOnSaturday,
		DoDaysOffChangeDuringLeave,
		EmployeeJobTitle,
		OfficeName,
		ReportingGroup,
		KeyEmployee)
		
	Select Distinct
		Demo.mapDataChangeDate,
		Demo.mapJobID,
		Demo.mapJobRunLogID,
		0,
		Demo.mapSystemID,
		Demo.mapClientID,
		'06',							--RecordType,
		Demo.CustomerNumber,			-- CustomerNumber
		Demo.EmployeeID,				-- EmployeeID
		'                                        ',	-- EmployeeWorkMailStreetAddress3
		'          ',					-- EmployeeWorkCity
		'           ',					-- EmployeeWorkPostalCode
		'               ',				-- ManagerFirstName
		'               ',				-- ManagerMiddleName
		'                         ',			-- ManagerLastName
		'Employee-relations@firstmidwest.com',			-- ManagerEmail
		'          ',					-- ManagerPhone
		'125000',					-- HoursWorkedInPast12Months
		NULL,						-- SalaryorHourlyWageIndicator
		'N',						-- WorkOnSunday
		'N',						-- WorkOnMonday
		'N',						-- WorkOnTuesday
		'N',						-- WorkOnWednesday
		'N',						-- WorkOnThursday
		'N',						-- WorkOnFriday
		'N',						-- WorkOnSaturday
		'Y',						-- DoDaysOffChangeDuringLeave
		NULL,						-- EmployeeJobTitle
		'First Midwest Bancorp Inc',			-- OfficeName
		'00' + Cov.Division,				-- ReportingGroup
		' '						-- KeyEmployee
	From DataIOTCSDemo Demo 
			LEFT JOIN DataIOTCSCoverage Cov 
					ON Cov.mapJobID = Demo.mapJobID
					AND Cov.mapClientID = Demo.mapClientID
					AND Cov.EmployeeID = Demo.EmployeeID
					AND Cov.Product = '0038'
	WHERE	Demo.mapJobID = @intJobID
	AND	Demo.mapClientID = @intClientID
	AND 	Demo.mapDirectionFlag = 1
*/

	UPDATE F2
	SET F2.mapErrorCode = 99
	from DataIOTCSFMLA2 F2
	where F2.mapjobid = @intJobID
		and F2.mapDirectionFlag = 0
		and exists (
			select F2A.mapRecordID
			from DataIOTCSFMLA2 F2A
			where F2A.mapjobid = @intJobID
				and F2A.mapDirectionFlag = 0
				and F2A.EmployeeID = F2.EmployeeID
				and F2A.mapRecordID < F2.mapRecordID)

/*
	Update FMLA2	
		Set 	ManagerEmail = 'Employee-relations@firstmidwest.com',
			OfficeName = 'First Midwest Bancorp Inc',
			ReportingGroup = '00' + Cov.Division
	From DataIOTCSFMLA2 FMLA2
				LEFT JOIN DataIOTCSCoverage Cov 
						ON Cov.mapJobID = FMLA2.mapJobID
						AND Cov.mapClientID = FMLA2.mapClientID
						AND Cov.EmployeeID = FMLA2.EmployeeID
						AND Cov.mapDirectionFlag = FMLA2.mapDirectionFlag
--						AND Cov.Product = '0038'
		WHERE	FMLA2.mapJobID = @intJobID
		AND	FMLA2.mapClientID = @intClientID
		AND 	FMLA2.mapDirectionFlag = 0
*/
	Update FMLA2	
		Set 	ManagerEmail = 
				CASE WHEN FMLA2.ManagerEmail IS NOT NULL THEN FMLA2.ManagerEmail ELSE FMLA2A.ManagerEmail END,
				--'Employee-relations@firstmidwest.com',
			OfficeName = 'First Midwest Bancorp Inc',
			EmployeeWorkMailStreetAddress3 = FMLA2A.EmployeeWorkMailStreetAddress3,
			EmployeeWorkCity = FMLA2A.EmployeeWorkCity,
			EmployeeWorkPostalCode = FMLA2A.EmployeeWorkPostalCode,
			ManagerFirstName = FMLA2A.ManagerFirstName,
			ManagerMiddleName = FMLA2A.ManagerMiddleName,
			ManagerLastName = FMLA2A.ManagerLastName,
			ManagerPhone = FMLA2A.ManagerPhone,
			HoursWorkedInPast12Months = FMLA2A.HoursWorkedInPast12Months,
			SalaryorHourlyWageIndicator = FMLA2A.SalaryorHourlyWageIndicator,
			WorkOnSunday = FMLA2A.WorkOnSunday,
			WorkOnMonday = FMLA2A.WorkOnMonday,
			WorkOnTuesday = FMLA2A.WorkOnTuesday,
			WorkOnWednesday = FMLA2A.WorkOnWednesday,
			WorkOnThursday = FMLA2A.WorkOnThursday,
			WorkOnFriday = FMLA2A.WorkOnFriday,
			WorkOnSaturday = FMLA2A.WorkOnSaturday,
			DoDaysOffChangeDuringLeave = FMLA2A.DoDaysOffChangeDuringLeave,
			EmployeeJobTitle = FMLA2A.EmployeeJobTitle
		
	From DataIOTCSFMLA2 FMLA2
				INNER JOIN DataIOTCSFMLA2 FMLA2A 
						ON FMLA2A.mapJobID = FMLA2.mapJobID
						AND FMLA2A.mapClientID = FMLA2.mapClientID
						AND FMLA2A.EmployeeID = FMLA2.EmployeeID
						AND FMLA2A.mapDirectionFlag = FMLA2.mapDirectionFlag
						AND FMLA2A.mapErrorCode = 99
						AND FMLA2A.ManagerEmail IS NOT NULL
		WHERE	FMLA2.mapJobID = @intJobID
		AND	FMLA2.mapClientID = @intClientID
		AND 	FMLA2.mapDirectionFlag = 0
		AND	FMLA2.mapErrorCode is NULL

	Update FMLA2	
		Set 	
			ReportingGroup = '00' + Cov.Division
	From DataIOTCSFMLA2 FMLA2
				INNER JOIN DataIOTCSCoverage Cov 
						ON Cov.mapJobID = FMLA2.mapJobID
						AND Cov.mapClientID = FMLA2.mapClientID
						AND Cov.EmployeeID = FMLA2.EmployeeID
						AND Cov.mapDirectionFlag = FMLA2.mapDirectionFlag
		WHERE	FMLA2.mapJobID = @intJobID
		AND	FMLA2.mapClientID = @intClientID
		AND 	FMLA2.mapDirectionFlag = 0
		AND	FMLA2.mapErrorCode is NULL

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
	/********************************************************************************************
	Dynamic Mapping: Error out FMLA2 from the main file. To be replaced with FMLA2 from second file
	********************************************************************************************/
		Set @varLogMsg = 'Error out original FMLA2 records'

/*			Update F1 Set mapErrorCode = 99
			from DataIOTCSFMLA2 F1
			where F1.mapjobid = @intJobID
			and F1.mapDirectionFlag = 0
			and F1.mapRecordID  in 
			(select min(F2.mapRecordID)
			from DataIOTCSFMLA2 F2
			where F2.mapjobid = @intJobID
			and F2.mapDirectionFlag = 0
			and F2.EmployeeID = F1.EmployeeID)
*/

/*
			UPDATE F2
			SET mapErrorCode = 99
			from DataIOTCSFMLA2 F2
			where F2.mapjobid = @intJobID
			and F2.mapDirectionFlag = 0
			AND F2.ManagerFirstName IS NULL
*/


			UPDATE F2
			SET mapErrorCode = 99
			from DataIOTCSCoverage F2
			where F2.mapjobid = @intJobID
			and F2.mapDirectionFlag = 0
--			AND F2.Earnings = '00000000'
			AND F2.Product = '0000'

/*   -------

			UPDATE F1
			SET mapErrorCode = 99
			from DataIOTCSFMLA2 F1
			where F1.mapjobid = @intJobID
			and F1.mapDirectionFlag = 1
			and F1.mapRecordID  in 
			(select min(F2.mapRecordID)
			from DataIOTCSFMLA2 F2
			where F2.mapjobid = @intJobID
			and F2.mapDirectionFlag = 1
			and F2.EmployeeID = F1.EmployeeID
			group by F2.EmployeeID having count(*) > 1)
*/ 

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
