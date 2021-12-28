CREATE PROCEDURE stage.sp_DataIO_Copy_DataIO_Inbound_to_Outbound_TCS_All
							(
								@intClientID			int,
								@intJobID 				int,
								@intDirectionFlagSource	int,
								@intDirectionFlagDest	int
							)


AS


/******************************************************************
Purpose :	This Proc will copy the DataIO TCS tables.
			Table(s):	DataIOTCSHeader,
						DataIOTCSDemo,
						DataIOTCSCoverage,
						DataIOTCSDeduction,
						DataIOTCSFMLA1,
						DataIOTCSFMLA2,
						DataIOTCSTrailer

Inputs  :   mapJobID
			mapJobRunLogID
			mapDirectionFlag (source)
			mapDirectionFlag (destination)
		
Returns :   None

Authors	:	Jeremy Gannaway			11/08/2010

History:	
			Larry Huse 11/3/15
				Updated the code that inserts into DataIOTCSTables to improve performance.
				It does not now use any temp tables with drop column statements.
				
			Gopala  12/14/2018
				Added Critical Illness Fields to the Coverage record
			
			Jay Buckley 5/29/2019
				Added ICE fields and FileVersion to Header, Demo and Coverage records
Notes:

*******************************************************************/

DECLARE	@intError			int
DECLARE	@varMessage			varchar(2000)
DECLARE	@varSPName			varchar(100)
DECLARE @varLogMsg			varchar(255)

DECLARE	@intJobRunLogID		int
DECLARE	@vcRegValue			varchar(255)

SET		@varSPName = 'sp_DataIO_Copy_DataIO_Inbound_to_Outbound_TCS_All'

EXEC	sp_mapGetDBRegValue @intClientID, 
							@intJobID, 
							'CurrentJobRunLogID',
							@vcRegValue OUTPUT
							
SET		@intJobRunLogID	= @vcRegValue

/******************************************************************
 Copy the DataIOTCSHeader table
*******************************************************************/
SET		@varLogMsg = 'Copy the DataIOTCSHeader table'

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
           ,[EnrollmentType]
           ,[Filler6]
		   ,[MessageID]
		   ,[FileVersion])			-- Jay 5/29/2019
SELECT GetDate()					--[mapDataChangeDate]
      ,[mapJobID]
      ,[mapJobRunLogID]
      ,@intDirectionFlagDest		--[mapDirectionFlag]
      ,[mapSystemID]
      ,[mapClientID]
      ,[mapRecordType]
      ,[mapActionCode]
      ,[mapErrorCode]
      ,[RecordType]
      ,[ProcessDateTime]
      ,[CustomerNumber]
      ,[CustomerName]
      ,[EnrollmentType]
      ,[Filler6]
	  ,[MessageID]
	  ,[FileVersion]				-- Jay 5/29/2019
FROM	DataIOTCSHeader
WHERE	mapJobID			= @intJobID
	AND	mapDirectionFlag	= @intDirectionFlagSource


/*
SELECT	*
INTO	#tmpDataIOTCSHeader
FROM	DataIOTCSHeader
WHERE	mapJobID			= @intJobID
	AND	mapDirectionFlag	= @intDirectionFlagSource
	
UPDATE	#tmpDataIOTCSHeader
SET		mapDataChangeDate	= GetDate(),
		mapDirectionFlag	= @intDirectionFlagDest

ALTER TABLE #tmpDataIOTCSHeader DROP COLUMN mapRecordID

INSERT INTO	DataIOTCSHeader
SELECT	*
FROM	#tmpDataIOTCSHeader

DROP TABLE	#tmpDataIOTCSHeader
*/

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
	
/******************************************************************
 Copy the DataIOTCSDemo table
*******************************************************************/	
SET		@varLogMsg = 'Copy the DataIOTCSDemo table'

INSERT INTO [dbo].[DataIOTCSDemo]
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
           ,[CustomerNumber]
           ,[EmployeeID]
           ,[EmployeeIDType]
           ,[EmployeeFirstName]
           ,[EmployeeMiddleName]
           ,[EmployeeLastName]
           ,[StreetAddress1]
           ,[StreetAddress2]
           ,[StreetAddress3]
           ,[City]
           ,[ResidenceStateProvince]
           ,[PostalCode]
           ,[CountryCode]
           ,[WorkStateProvince]
           ,[DateofBirth]
           ,[Gender]
           ,[MaritalStatus]
           ,[Occupation]
           ,[HireDate]
           ,[EmploymentTerminationDate]
           ,[EmploymentStatus]
           ,[WeeklyScheduledWorkHours]
           ,[DateofLastSalaryChange]
           ,[AccommodatesRestrictions]
           ,[SickPayHours]
           ,[EmployeeTaxpayerID]
           ,[OriginalHireDate]
           ,[Filler29]
		   ,[EmployeeTobaccoUse]		-- Jay 5/29/2019
		   ,[SpouseDateofBirth])		-- Jay 5/29/2019
SELECT GetDate()				-- [mapDataChangeDate]
      ,[mapJobID]
      ,[mapJobRunLogID]
      ,@intDirectionFlagDest	-- [mapDirectionFlag]
      ,[mapSystemID]
      ,[mapClientID]
      ,[mapRecordType]
      ,[mapActionCode]
      ,[mapErrorCode]
      ,[RecordType]
      ,[CustomerNumber]
      ,[EmployeeID]
      ,[EmployeeIDType]
      ,[EmployeeFirstName]
      ,[EmployeeMiddleName]
      ,[EmployeeLastName]
      ,[StreetAddress1]
      ,[StreetAddress2]
      ,[StreetAddress3]
      ,[City]
      ,[ResidenceStateProvince]
      ,[PostalCode]
      ,[CountryCode]
      ,[WorkStateProvince]
      ,[DateofBirth]
      ,[Gender]
      ,[MaritalStatus]
      ,[Occupation]
      ,[HireDate]
      ,[EmploymentTerminationDate]
      ,[EmploymentStatus]
      ,[WeeklyScheduledWorkHours]
      ,[DateofLastSalaryChange]
      ,[AccommodatesRestrictions]
      ,[SickPayHours]
      ,[EmployeeTaxpayerID]
      ,[OriginalHireDate]
      ,[Filler29]
	  ,[EmployeeTobaccoUse]			-- Jay 5/29/2019
	  ,[SpouseDateofBirth]			-- Jay 5/29/2019
  FROM [dbo].[DataIOTCSDemo]
WHERE	mapJobID			= @intJobID
	AND	mapDirectionFlag	= @intDirectionFlagSource

/*
SELECT	*
INTO	#tmpDataIOTCSDemo
FROM	DataIOTCSDemo
WHERE	mapJobID			= @intJobID
	AND	mapDirectionFlag	= @intDirectionFlagSource
	
UPDATE	#tmpDataIOTCSDemo
SET		mapDataChangeDate	= GetDate(),
		mapDirectionFlag	= @intDirectionFlagDest

ALTER TABLE #tmpDataIOTCSDemo DROP COLUMN mapRecordID

INSERT INTO	DataIOTCSDemo
SELECT	*
FROM	#tmpDataIOTCSDemo

DROP TABLE	#tmpDataIOTCSDemo
*/

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

IF @@ERROR != 0 
	BEGIN
		SET @intError = 2
		GOTO ERRORHANDLER
	END

/******************************************************************
 Copy the DataIOTCSCoverage table
*******************************************************************/
SET		@varLogMsg = 'Copy the DataIOTCSCoverage table'

INSERT INTO [dbo].[DataIOTCSCoverage]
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
           ,[Filler14]
           ,[EmployeeBenefitAmount]
           ,[SpouseIndicator]
		   ,[SpouseEffectiveDateofCoverage]			-- Jay 5/29/2019
		   ,[SpouseTerminationDate]					-- Jay 5/29/2019
		   ,[ChildEffectiveDateofCoverage]			-- Jay 5/29/2019
		   ,[ChildTerminationDate]					-- Jay 5/29/2019
		   ,[AlternateClaimsReportingDivision])		-- Jay 5/29/2019
SELECT GetDate()							-- [mapDataChangeDate]
      ,[mapJobID]
      ,[mapJobRunLogID]
      ,@intDirectionFlagDest				-- [mapDirectionFlag]
      ,[mapSystemID]
      ,[mapClientID]
      ,[mapRecordType]
      ,[mapActionCode]
      ,[mapErrorCode]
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
      ,[Filler14]
      ,[EmployeeBenefitAmount]
      ,[SpouseIndicator]
	  ,[SpouseEffectiveDateofCoverage]			-- Jay 5/29/2019
	  ,[SpouseTerminationDate]					-- Jay 5/29/2019
	  ,[ChildEffectiveDateofCoverage]			-- Jay 5/29/2019
	  ,[ChildTerminationDate]					-- Jay 5/29/2019
	  ,[AlternateClaimsReportingDivision]		-- Jay 5/29/2019
  FROM [dbo].[DataIOTCSCoverage]
WHERE	mapJobID			= @intJobID
	AND	mapDirectionFlag	= @intDirectionFlagSource

/*
SELECT	*
INTO	#tmpDataIOTCSCoverage
FROM	DataIOTCSCoverage
WHERE	mapJobID			= @intJobID
	AND	mapDirectionFlag	= @intDirectionFlagSource
	
UPDATE	#tmpDataIOTCSCoverage
SET		mapDataChangeDate	= GetDate(),
		mapDirectionFlag	= @intDirectionFlagDest

ALTER TABLE #tmpDataIOTCSCoverage DROP COLUMN mapRecordID

INSERT INTO	DataIOTCSCoverage
SELECT	*
FROM	#tmpDataIOTCSCoverage

DROP TABLE	#tmpDataIOTCSCoverage
*/

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

IF @@ERROR != 0 
	BEGIN
		SET @intError = 3
		GOTO ERRORHANDLER
	END

/******************************************************************
 Copy the DataIOTCSDeduction table
*******************************************************************/
SET		@varLogMsg = 'Copy the DataIOTCSDeduction table'

INSERT INTO [dbo].[DataIOTCSDeduction]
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
           ,[CustomerNumber]
           ,[EmployeeID]
           ,[DeductionType1]
           ,[DeductionAmount1]
           ,[DeductionPeriod1]
           ,[DeductionType2]
           ,[DeductionAmount2]
           ,[DeductionPeriod2]
           ,[DeductionType3]
           ,[DeductionAmount3]
           ,[DeductionPeriod3]
           ,[DeductionType4]
           ,[DeductionAmount4]
           ,[DeductionPeriod4]
           ,[DeductionType5]
           ,[DeductionAmount5]
           ,[DeductionPeriod5]
           ,[DeductionType6]
           ,[DeductionAmount6]
           ,[DeductionPeriod6]
           ,[DeductionType7]
           ,[DeductionAmount7]
           ,[DeductionPeriod7]
           ,[DeductionType8]
           ,[DeductionAmount8]
           ,[DeductionPeriod8]
           ,[Filler28])
SELECT GetDate()					--[mapDataChangeDate]
      ,[mapJobID]
      ,[mapJobRunLogID]
      ,@intDirectionFlagDest		--[mapDirectionFlag]
      ,[mapSystemID]
      ,[mapClientID]
      ,[mapRecordType]
      ,[mapActionCode]
      ,[mapErrorCode]
      ,[RecordType]
      ,[CustomerNumber]
      ,[EmployeeID]
      ,[DeductionType1]
      ,[DeductionAmount1]
      ,[DeductionPeriod1]
      ,[DeductionType2]
      ,[DeductionAmount2]
      ,[DeductionPeriod2]
      ,[DeductionType3]
      ,[DeductionAmount3]
      ,[DeductionPeriod3]
      ,[DeductionType4]
      ,[DeductionAmount4]
      ,[DeductionPeriod4]
      ,[DeductionType5]
      ,[DeductionAmount5]
      ,[DeductionPeriod5]
      ,[DeductionType6]
      ,[DeductionAmount6]
      ,[DeductionPeriod6]
      ,[DeductionType7]
      ,[DeductionAmount7]
      ,[DeductionPeriod7]
      ,[DeductionType8]
      ,[DeductionAmount8]
      ,[DeductionPeriod8]
      ,[Filler28]
  FROM [dbo].[DataIOTCSDeduction]
WHERE	mapJobID			= @intJobID
	AND	mapDirectionFlag	= @intDirectionFlagSource

/*
SELECT	*
INTO	#tmpDataIOTCSDeduction
FROM	DataIOTCSDeduction
WHERE	mapJobID			= @intJobID
	AND	mapDirectionFlag	= @intDirectionFlagSource
	
UPDATE	#tmpDataIOTCSDeduction
SET		mapDataChangeDate	= GetDate(),
		mapDirectionFlag	= @intDirectionFlagDest

ALTER TABLE #tmpDataIOTCSDeduction DROP COLUMN mapRecordID

INSERT INTO	DataIOTCSDeduction
SELECT	*
FROM	#tmpDataIOTCSDeduction

DROP TABLE	#tmpDataIOTCSDeduction
*/

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

IF @@ERROR != 0 
	BEGIN
		SET @intError = 4
		GOTO ERRORHANDLER
	END

/******************************************************************
 Copy the DataIOTCSFMLA1 table
*******************************************************************/
SET		@varLogMsg = 'Copy the DataIOTCSFMLA1 table'

INSERT INTO [dbo].[DataIOTCSFMLA1]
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
           ,[CustomerNumber]
           ,[EmployeeID]
           ,[EmployeeHomePhone]
           ,[EmployeeWorkPhone]
           ,[EmployeeWorkPhoneExtension]
           ,[EmployeeHomeEmail]
           ,[EmployeeWorkEmail]
           ,[EmployeeWorkMailStreetAddress1]
           ,[EmployeeWorkMailStreetAddress2]
           ,[Filler11])
SELECT GetDate()					--[mapDataChangeDate]
      ,[mapJobID]
      ,[mapJobRunLogID]
      ,@intDirectionFlagDest		--[mapDirectionFlag]
      ,[mapSystemID]
      ,[mapClientID]
      ,[mapRecordType]
      ,[mapActionCode]
      ,[mapErrorCode]
      ,[RecordType]
      ,[CustomerNumber]
      ,[EmployeeID]
      ,[EmployeeHomePhone]
      ,[EmployeeWorkPhone]
      ,[EmployeeWorkPhoneExtension]
      ,[EmployeeHomeEmail]
      ,[EmployeeWorkEmail]
      ,[EmployeeWorkMailStreetAddress1]
      ,[EmployeeWorkMailStreetAddress2]
      ,[Filler11]
  FROM [dbo].[DataIOTCSFMLA1]
WHERE	mapJobID			= @intJobID
	AND	mapDirectionFlag	= @intDirectionFlagSource

/*
SELECT	*
INTO	#tmpDataIOTCSFMLA1
FROM	DataIOTCSFMLA1
WHERE	mapJobID			= @intJobID
	AND	mapDirectionFlag	= @intDirectionFlagSource
	
UPDATE	#tmpDataIOTCSFMLA1
SET		mapDataChangeDate	= GetDate(),
		mapDirectionFlag	= @intDirectionFlagDest

ALTER TABLE #tmpDataIOTCSFMLA1 DROP COLUMN mapRecordID

INSERT INTO	DataIOTCSFMLA1
SELECT	*
FROM	#tmpDataIOTCSFMLA1

DROP TABLE	#tmpDataIOTCSFMLA1
*/

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

IF @@ERROR != 0 
	BEGIN
		SET @intError = 5
		GOTO ERRORHANDLER
	END

/******************************************************************
 Copy the DataIOTCSFMLA2 table
*******************************************************************/
SET		@varLogMsg = 'Copy the DataIOTCSFMLA2 table'

INSERT INTO [dbo].[DataIOTCSFMLA2]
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
           ,[CustomerNumber]
           ,[EmployeeID]
           ,[EmployeeWorkMailStreetAddress3]
           ,[EmployeeWorkCity]
           ,[EmployeeWorkPostalCode]
           ,[ManagerFirstName]
           ,[ManagerMiddleName]
           ,[ManagerLastName]
           ,[ManagerEmail]
           ,[ManagerPhone]
           ,[HoursWorkedInPast12Months]
           ,[SalaryorHourlyWageIndicator]
           ,[WorkOnSunday]
           ,[WorkOnMonday]
           ,[WorkOnTuesday]
           ,[WorkOnWednesday]
           ,[WorkOnThursday]
           ,[WorkOnFriday]
           ,[WorkOnSaturday]
           ,[DoDaysOffChangeDuringLeave]
           ,[EmployeeJobTitle]
           ,[OfficeName]
           ,[ReportingGroup]
           ,[KeyEmployee]
           ,[Filler26])
SELECT GetDate()				-- [mapDataChangeDate]
      ,[mapJobID]
      ,[mapJobRunLogID]
      ,@intDirectionFlagDest	--[mapDirectionFlag]
      ,[mapSystemID]
      ,[mapClientID]
      ,[mapRecordType]
      ,[mapActionCode]
      ,[mapErrorCode]
      ,[RecordType]
      ,[CustomerNumber]
      ,[EmployeeID]
      ,[EmployeeWorkMailStreetAddress3]
      ,[EmployeeWorkCity]
      ,[EmployeeWorkPostalCode]
      ,[ManagerFirstName]
      ,[ManagerMiddleName]
      ,[ManagerLastName]
      ,[ManagerEmail]
      ,[ManagerPhone]
      ,[HoursWorkedInPast12Months]
      ,[SalaryorHourlyWageIndicator]
      ,[WorkOnSunday]
      ,[WorkOnMonday]
      ,[WorkOnTuesday]
      ,[WorkOnWednesday]
      ,[WorkOnThursday]
      ,[WorkOnFriday]
      ,[WorkOnSaturday]
      ,[DoDaysOffChangeDuringLeave]
      ,[EmployeeJobTitle]
      ,[OfficeName]
      ,[ReportingGroup]
      ,[KeyEmployee]
      ,[Filler26]
  FROM [dbo].[DataIOTCSFMLA2]
WHERE	mapJobID			= @intJobID
	AND	mapDirectionFlag	= @intDirectionFlagSource

/*
SELECT	*
INTO	#tmpDataIOTCSFMLA2
FROM	DataIOTCSFMLA2
WHERE	mapJobID			= @intJobID
	AND	mapDirectionFlag	= @intDirectionFlagSource
	
UPDATE	#tmpDataIOTCSFMLA2
SET		mapDataChangeDate	= GetDate(),
		mapDirectionFlag	= @intDirectionFlagDest

ALTER TABLE #tmpDataIOTCSFMLA2 DROP COLUMN mapRecordID

INSERT INTO	DataIOTCSFMLA2
SELECT	*
FROM	#tmpDataIOTCSFMLA2

DROP TABLE	#tmpDataIOTCSFMLA2
*/

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

IF @@ERROR != 0 
	BEGIN
		SET @intError = 6
		GOTO ERRORHANDLER
	END

/******************************************************************
 Copy the DataIOTCSTrailer table
*******************************************************************/
SET		@varLogMsg = 'Copy the DataIOTCSTrailer table'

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
           ,[CustomerNumber]
           ,[TotalIndividualBasicDataRecords]
           ,[TotalCoverageRecords]
           ,[TotalPaymentDeductionRecords]
           ,[TotalFMLA1DataRecords]
           ,[TotalFMLA2DataRecords]
           ,[Filler8])
SELECT GetDate()				--[mapDataChangeDate]
      ,[mapJobID]
      ,[mapJobRunLogID]
      ,@intDirectionFlagDest	--[mapDirectionFlag]
      ,[mapSystemID]
      ,[mapClientID]
      ,[mapRecordType]
      ,[mapActionCode]
      ,[mapErrorCode]
      ,[RecordType]
      ,[CustomerNumber]
      ,[TotalIndividualBasicDataRecords]
      ,[TotalCoverageRecords]
      ,[TotalPaymentDeductionRecords]
      ,[TotalFMLA1DataRecords]
      ,[TotalFMLA2DataRecords]
      ,[Filler8]
  FROM [dbo].[DataIOTCSTrailer]
WHERE	mapJobID			= @intJobID
	AND	mapDirectionFlag	= @intDirectionFlagSource

/*
SELECT	*
INTO	#tmpDataIOTCSTrailer
FROM	DataIOTCSTrailer
WHERE	mapJobID			= @intJobID
	AND	mapDirectionFlag	= @intDirectionFlagSource
	
UPDATE	#tmpDataIOTCSTrailer
SET		mapDataChangeDate	= GetDate(),
		mapDirectionFlag	= @intDirectionFlagDest

ALTER TABLE #tmpDataIOTCSTrailer DROP COLUMN mapRecordID

INSERT INTO	DataIOTCSTrailer
SELECT	*
FROM	#tmpDataIOTCSTrailer

DROP TABLE	#tmpDataIOTCSTrailer
*/

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

IF @@ERROR != 0 
	BEGIN
		SET @intError = 7
		GOTO ERRORHANDLER
	END
	

RETURN


ERRORHANDLER:
	--Get the SP Name from the SysObjects Table
	SELECT	@varSPName = Name
	FROM	SysObjects
	WHERE	ID = @@PROCID

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error - There was a problem copying DataIOTCSHeader records. '
			WHEN 2 THEN 'Error - There was a problem copying DataIOTCSDemo records. '
			WHEN 3 THEN 'Error - There was a problem copying DataIOTCSCoverage records. '
			WHEN 4 THEN 'Error - There was a problem copying DataIOTCSDeduction records. '
			WHEN 5 THEN 'Error - There was a problem copying DataIOTCSFMLA1 records. '
			WHEN 6 THEN 'Error - There was a problem copying DataIOTCSFMLA2 records. '
			WHEN 7 THEN 'Error - There was a problem copying DataIOTCSTrailer records. '			
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN