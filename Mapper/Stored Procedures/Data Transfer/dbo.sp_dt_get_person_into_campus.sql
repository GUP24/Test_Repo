SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_dt_get_person_into_campus    Script Date: 4/5/2002 10:25:34 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_dt_get_person_into_campus]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_dt_get_person_into_campus]
GO

CREATE PROCEDURE [dbo].[sp_dt_get_person_into_campus]
	@mapJobsId 		int

/******************************************************************
Purpose :   This stored procedure will move the information from Person to PersonCampus
		It will:
			1) Retrieve data from the mapFieldRelations table to determine if a change to a
				particular field will cause an update and trigger an update
				
			2) Verify data from Campus against Mapper and will:
				- Insert new record, if the SSNs for a person does not matched, into a
				designated destination server
							
				- Update an existing record in the Mapper database
Inputs  :		@mapJobsId	Job ID   

Returns :   None

Authors :	Christopher Richards	Created
		Consutants		Created

		Hung Bui		Modified	07/17/2001
					1) Add @mapJobsId as input
					2) Add variables and codes for LinkedServer instead of hard coding
					3) Cleaning up

		Hung Bui		Modified	07/27/2001
					Make changes according to new design
*******************************************************************/

AS

SET NOCOUNT ON

-- Variables for Personscampus table
DECLARE @inteMapEmployersID 	int
DECLARE @inteMapJobsID 			int
DECLARE @inteMapFileLoadLogID 	int
DECLARE @intPersonsID 			int
DECLARE @intEmployersLocationID int
DECLARE @inteeSalutationID 		int
DECLARE @vFirstName 			varchar(50)
DECLARE @vMiddleName 			varchar(15)	
DECLARE @vLastName 				varchar(50)
DECLARE @inteeGenderID 			int
DECLARE @cSSN 					char(11)
DECLARE @cTaxID 				char(11)
DECLARE @sdtDateOfBirth 		smalldatetime
DECLARE @inteeMaritalStatusID 	int
DECLARE @vTitle 				varchar(50)
DECLARE @vAddress 				varchar(50)
DECLARE @vAddress2 				varchar(50)
DECLARE @vcity 					varchar(30)
DECLARE @cstate 				char(2)
DECLARE @vzip 					varchar(10)
DECLARE @cHomePhone 			char(20)
DECLARE @cworkPhone 			char(20)
DECLARE @ccellularPhone 		char(20)
DECLARE @cfax 					char(20)
DECLARE @vemail 				varchar(50)
DECLARE @inteeClassID 			int
DECLARE @inteePersonStatusID 	int
DECLARE @sHireDate 				smalldatetime
DECLARE @sAdjustedHireDate 		smalldatetime
DECLARE @sTerminationDate 		smalldatetime
DECLARE @sLastTerminationDate 	smalldatetime 
DECLARE @sRetirementDate 		smalldatetime
DECLARE @sLeaveofAbsenceDate 	smalldatetime
DECLARE @sDeathDate 			smalldatetime
DECLARE @sClassDate 			smalldatetime
DECLARE @vUserName 				varchar(50) 
DECLARE @intLogonID 			int
DECLARE @fNbOfPayChecks 		float
DECLARE @vEmployerKey 			varchar(30)
DECLARE @intOrgField1ID 		int
DECLARE @intOrgField2ID 		int
DECLARE @intOrgField3ID 		int
DECLARE @intOrgField4ID 		int
DECLARE @intOrgField5ID 		int
DECLARE @intOrgField6ID 		int
DECLARE @intOrgField7ID 		int
DECLARE @intOrgField8ID 		int
DECLARE @intOrgField9ID 		int
DECLARE @mSalary1Value 			money
DECLARE @mSalary2Value 			money
DECLARE @mSalary3Value 			money
DECLARE @sOrgDate1 				smalldatetime
DECLARE @sOrgDate2 				smalldatetime
DECLARE @sOrgDate3 				smalldatetime
DECLARE @sOrgDate4 				smalldatetime
DECLARE @sOrgDate5 				smalldatetime
DECLARE @mupdateNum 			money
DECLARE @tCOBRAFlag 			tinyint
DECLARE @rDataChangeDate 		RecordChangeDate
DECLARE @intAuditLogonID 		int


-- Variables for Persons table
DECLARE @inteMapEmployersID1 	int
DECLARE @inteMapJobsID1 		int
DECLARE @inteMapFileLoadLogID1 	int
DECLARE @intPersonsID1 			int
DECLARE @intCampusPersonsID1 			int
DECLARE @intEmployersLocationID1 int
DECLARE @inteeSalutationID1 	int
DECLARE @vFirstName1 			varchar(50)
DECLARE @vMiddleName1 			varchar(15)	
DECLARE @vLastName1 			varchar(50)
DECLARE @inteeGenderID1 		int
DECLARE @cSSN1 					char(11)
DECLARE @cTaxID1 				char(11)
DECLARE @sdtDateOfBirth1 		smalldatetime
DECLARE @inteeMaritalStatusID1 	int
DECLARE @vTitle1 				varchar(50)
DECLARE @vAddress1 				varchar(50)
DECLARE @vAddress21				varchar(50)
DECLARE @vcity1 				varchar(30)
DECLARE @cstate1 				char(2)
DECLARE @vzip1 					varchar(10)
DECLARE @cHomePhone1 			char(20)
DECLARE @cworkPhone1 			char(20)
DECLARE @ccellularPhone1 		char(20)
DECLARE @cfax1 					char(20)
DECLARE @vemail1 				varchar(50)
DECLARE @inteeClassID1 			int
DECLARE @inteePersonStatusID1 	int
DECLARE @sHireDate1 			smalldatetime
DECLARE @sAdjustedHireDate1 	smalldatetime
DECLARE @sTerminationDate1 		smalldatetime
DECLARE @sLastTerminationDate1 	smalldatetime 
DECLARE @sRetirementDate1 		smalldatetime
DECLARE @sLeaveofAbsenceDate1 	smalldatetime
DECLARE @sDeathDate1 			smalldatetime
DECLARE @sClassDate1 			smalldatetime
DECLARE @vUserName1 			varchar(50) 
DECLARE @intLogonID1 			int
DECLARE @fNbOfPayChecks1 		float
DECLARE @vEmployerKey1 			varchar(30)
DECLARE @intOrgField1ID1 		int
DECLARE @intOrgField2ID1 		int
DECLARE @intOrgField3ID1 		int
DECLARE @intOrgField4ID1 		int
DECLARE @intOrgField5ID1 		int
DECLARE @intOrgField6ID1 		int
DECLARE @intOrgField7ID1 		int
DECLARE @intOrgField8ID1 		int
DECLARE @intOrgField9ID1 		int
DECLARE @mSalary1Value1 		money
DECLARE @mSalary2Value1 		money
DECLARE @mSalary3Value1 		money
DECLARE @sOrgDate11 			smalldatetime
DECLARE @sOrgDate21 			smalldatetime
DECLARE @sOrgDate31 			smalldatetime
DECLARE @sOrgDate41 			smalldatetime
DECLARE @sOrgDate51 			smalldatetime
DECLARE @mupdateNum1 			money
DECLARE @tCOBRAFlag1 			tinyint
DECLARE @rDataChangeDate1 		RecordChangeDate
DECLARE @intAuditLogonID1 		int
DECLARE @cChangeFlag1 			char
DECLARE @fMaxRec 				float


-- Declare the boolean variables to check the update
DECLARE @beMapEmployersID 		int
DECLARE @beMapJobsID 			int
DECLARE @beMapFileLoadLogID 	int
DECLARE @bPersonsID 			int
DECLARE @bEmployersLocationID 	int
DECLARE @beeSalutationID 		int
DECLARE @bFirstName 			int
DECLARE @bMiddleName 			int
DECLARE @bLastName 				int
DECLARE @beGenderID 			int
DECLARE @bSSN 					int
DECLARE @bTaxID 				int
DECLARE @bdtDateOfBirth 		int
DECLARE @beMaritalStatusID 		int
DECLARE @bTitle 				int
DECLARE @bAddress 				int
DECLARE @bAddress2 				int
DECLARE @bcity 					int
DECLARE @bstate 				int
DECLARE @bzip 					int
DECLARE @bHomePhone 			int
DECLARE @bworkPhone 			int
DECLARE @bcellularPhone 		int
DECLARE @bfax 					int
DECLARE @bemail 				int
DECLARE @beClassID 				int
DECLARE @bePersonStatusID 		int
DECLARE @bHireDate 				int
DECLARE @bAdjustedHireDate 		int
DECLARE @bTerminationDate 		int
DECLARE @bLastTerminationDate 	int
DECLARE @bRetirementDate 		int
DECLARE @bLeaveofAbsenceDate 	int
DECLARE @bDeathDate 			int
DECLARE @bClassDate 			int
DECLARE @bUserName 				int
DECLARE @bLogonID 				int
DECLARE @bNbOfPayChecks 		int
DECLARE @bEmployerKey 			int
DECLARE @bOrgField1ID 			int
DECLARE @bOrgField2ID 			int
DECLARE @bOrgField3ID 			int
DECLARE @bOrgField4ID 			int
DECLARE @bOrgField5ID 			int
DECLARE @bOrgField6ID 			int
DECLARE @bOrgField7ID 			int
DECLARE @bOrgField8ID 			int
DECLARE @bOrgField9ID 			int
DECLARE @bSalary1Value			int
DECLARE @bSalary2Value 			int
DECLARE @bSalary3Value 			int
DECLARE @bOrgDate1 				int
DECLARE @bOrgDate2 				int
DECLARE @bOrgDate3 				int
DECLARE @bOrgDate4 				int
DECLARE @bOrgDate5 				int
DECLARE @bupdateNum				int
DECLARE @bCOBRAFlag 			int
DECLARE @bDataChangeDate 		int
DECLARE @bAuditLogonID 			int
DECLARE @bChangeFlag 			int
DECLARE @FieldName 				varchar(50)


-- Declare variables for trigger update flag field 
DECLARE @teMapEmployersID 		int
DECLARE @teMapJobsID 			int
DECLARE @teMapFileLoadLogID 	int
DECLARE @tPersonsID 			int
DECLARE @tEmployersLocationID 	int
DECLARE @teeSalutationID 		int
DECLARE @tFirstName 			int
DECLARE @tMiddleName 			int
DECLARE @tLastName 				int
DECLARE @teGenderID 			int
DECLARE @tSSN 					int
DECLARE @tTaxID 				int
DECLARE @tdtDateOfBirth 		int
DECLARE @teMaritalStatusID 		int
DECLARE @tTitle 				int
DECLARE @tAddress 				int
DECLARE @tAddress2 				int
DECLARE @tcity 					int
DECLARE @tstate 				int
DECLARE @tzip 					int
DECLARE @tHomePhone 			int
DECLARE @tworkPhone 			int
DECLARE @tcellularPhone 		int
DECLARE @tfax 					int
DECLARE @temail 				int
DECLARE @teClassID 				int
DECLARE @tePersonStatusID 		int
DECLARE @tHireDate 				int
DECLARE @tAdjustedHireDate 		int
DECLARE @tTerminationDate 		int
DECLARE @tLastTerminationDate 	int
DECLARE @tRetirementDate 		int
DECLARE @tLeaveofAbsenceDate 	int
DECLARE @tDeathDate 			int
DECLARE @tClassDate 			int
DECLARE @tUserName 				int
DECLARE @tLogonID 				int
DECLARE @tNbOfPayChecks 		int
DECLARE @tEmployerKey 			int
DECLARE @tOrgField1ID 			int
DECLARE @tOrgField2ID 			int
DECLARE @tOrgField3ID 			int
DECLARE @tOrgField4ID 			int
DECLARE @tOrgField5ID 			int
DECLARE @tOrgField6ID 			int
DECLARE @tOrgField7ID 			int
DECLARE @tOrgField8ID 			int
DECLARE @tOrgField9ID 			int
DECLARE @tSalary1Value 			int
DECLARE @tSalary2Value 			int
DECLARE @tSalary3Value 			int
DECLARE @tOrgDate1 				int
DECLARE @tOrgDate2 				int
DECLARE @tOrgDate3 				int
DECLARE @tOrgDate4 				int
DECLARE @tOrgDate5 				int
DECLARE @tupdateNum 			int
DECLARE @ttCOBRAFlag 			int
DECLARE @tDataChangeDate 		int
DECLARE @tAuditLogonID 			int 
DECLARE @tChangeFlag 			int
DECLARE @trgupValue 			int
DECLARE @TestUpdate 			int
DECLARE @TypeOfTrans 			char(1)
DECLARE @nvarSqlup 					nvarchar(200)


-- Variables store LinkServer information
DECLARE @varServerName 			varchar(255)
DECLARE @varDatabaseName 		varchar(255)
DECLARE @varUserName 			varchar(255)
DECLARE @varPassword 			varchar(255)
DECLARE @intCurrentDatabase 	int
DECLARE @varDirection			varchar(3)
DECLARE @intSourceServerID 		int
DECLARE @intDestServerID		int
DECLARE @intServerID			int


-- Variable for getting dynamic sql
DECLARE @nvarSql 	nvarchar(3000)   
DECLARE @nvarSql1 	nvarchar(3500)  


DECLARE @intErrNo 			int
DECLARE @intReturnStatus 	int
DECLARE @vcMsg				varchar(255)	-- Store error message string


-- Initialize the boolean variables to 0
SELECT @beMapEmployersID = 0
SELECT @beMapJobsID = 0
SELECT @beMapFileLoadLogID = 0
SELECT @bPersonsID = 0
SELECT @bEmployersLocationID = 0
SELECT @beeSalutationID = 0
SELECT @bFirstName = 0
SELECT @bMiddleName = 0
SELECT @bLastName = 0
SELECT @beGenderID = 0
SELECT @bSSN = 0
SELECT @bTaxID = 0
SELECT @bdtDateOfBirth = 0
SELECT @beMaritalStatusID = 0
SELECT @bTitle = 0
SELECT @bAddress = 0
SELECT @bAddress2 = 0
SELECT @bcity = 0
SELECT @bstate = 0
SELECT @bzip = 0
SELECT @bHomePhone = 0
SELECT @bworkPhone = 0
SELECT @bcellularPhone = 0
SELECT @bfax = 0
SELECT @bemail = 0
SELECT @beClassID = 0
SELECT @bePersonStatusID = 0
SELECT @bHireDate = 0
SELECT @bAdjustedHireDate = 0
SELECT @bTerminationDate = 0
SELECT @bLastTerminationDate = 0
SELECT @bRetirementDate = 0
SELECT @bLeaveofAbsenceDate = 0
SELECT @bDeathDate = 0
SELECT @bClassDate = 0
SELECT @bUserName = 0
SELECT @bLogonID = 0
SELECT @bNbOfPayChecks = 0
SELECT @bEmployerKey = 0
SELECT @bOrgField1ID = 0
SELECT @bOrgField2ID = 0
SELECT @bOrgField3ID = 0
SELECT @bOrgField4ID = 0
SELECT @bOrgField5ID = 0
SELECT @bOrgField6ID = 0
SELECT @bOrgField7ID = 0
SELECT @bOrgField8ID = 0
SELECT @bOrgField9ID = 0
SELECT @bSalary1Value = 0
SELECT @bSalary2Value = 0
SELECT @bSalary3Value = 0
SELECT @bOrgDate1 = 0
SELECT @bOrgDate2 = 0
SELECT @bOrgDate3 = 0
SELECT @bOrgDate4 = 0
SELECT @bOrgDate5 = 0
SELECT @bupdateNum = 0
SELECT @bCOBRAFlag = 0
SELECT @bDataChangeDate = 0
SELECT @bAuditLogonID = 0

SET @intErrNo = 0

PRINT '----- START -----'

-- Declare a cursor to set the values of the boolean variables
DECLARE FieldName_Flag_Cursor CURSOR FOR 
	SELECT 	UPPER(LTRIM(RTRIM(FieldName))), triggerUpdateFlag  

	FROM 	dbo.mapFieldRelations 

	WHERE 	mapJobsID = @mapJobsId
	AND		SourceTableName = 'PERSONS' 
	AND 	UpdateFlag = 1

PRINT '----- Open FieldName_Flag_Cursor -----'

-- Open Cursor --
OPEN  FieldName_Flag_Cursor

-- Looping through cursor
-- 	If a field name matched
-- 		set update boolean variable for that field to 1
-- 		set trigger update variable for that field to value retrieved from the table

FETCH NEXT FROM FieldName_Flag_Cursor into @FieldName, @trgupValue

WHILE @@FETCH_STATUS = 0
	BEGIN

		IF @FieldName = 'EMAPEMPLOYERSID'
			BEGIN
				SET @beMapEmployersID = 1
				SET @teMapEmployersID = @trgupValue 
			END

		IF @FieldName = 'EMAPJOBSID'
			BEGIN
				SET @beMapJobsID = 1 
				SET @teMapJobsID =  @trgupValue 
			END

		IF @FieldName = 'EMAPFILELOADLOGID'
			BEGIN
				SET  @beMapFileLoadLogID = 1 
				SET  @teMapFileLoadLogID = @trgupValue
			END 

		IF @FieldName = 'PERSONSID'
			BEGIN 
				SET @bPersonsID = 1 
				SET @tPersonsID = @trgupValue
			END 

		IF @FieldName = 'EMPLOYERSLOCATIONID'
			BEGIN
				SET @bEmployersLocationID = 1
				SET @tEmployersLocationID = @trgupValue 
			END

		IF @FieldName = 'EESALUTATIONID' 
			BEGIN
				SET @beeSalutationID = 1 
				SET @teeSalutationID = @trgupValue 
			END

		IF @FieldName = 'FIRSTNAME'
			BEGIN
				SET @bFirstName = 1 
				SET @tFirstName = @trgupValue 
			END

		IF @FieldName = 'MIDDLENAME'
			BEGIN
				SET @bMiddleName = 1 
				SET @tMiddleName = @trgupValue 
			END

		IF @FieldName = 'LASTNAME'
			BEGIN
				SET @bLastName = 1 
				SET @tLastName = @trgupValue 
			END

		IF @FieldName = 'EEGENDERID'
			BEGIN 
				SET @beGenderID = 1 
				SET @teGenderID = @trgupValue 
			END

		IF @FieldName = 'SSN'
			BEGIN
				SET @bSSN = 1 
				SET @tSSN =  @trgupValue 
			END

		IF @FieldName = 'TAXID'
			BEGIN
				SET @bTaxID = 1 
				SET @tTaxID = @trgupValue 
			END

		IF @FieldName = 'DATEOFBIRTH'
			BEGIN
				SET @bdtDateOfBirth = 1 
				SET @tdtDateOfBirth = @trgupValue 
			END

		IF @FieldName = 'EEMARITALSTATUSID'
			BEGIN
				SET @beMaritalStatusID = 1
				SET @teMaritalStatusID = @trgupValue 
			END

		IF @FieldName = 'TITLE'
			BEGIN
				SET @bTitle = 1 
				SET @tTitle = @trgupValue
			END 

		IF @FieldName = 'ADDRESS'
			BEGIN
				SET @bAddress = 1 
				SET @tAddress = @trgupValue 
			END

		IF @FieldName = 'ADDRESS2'
			BEGIN
				SET @bAddress2 = 1
				SET @tAddress2 = @trgupValue 
			END

		IF @FieldName = 'CITY'
			BEGIN
				SET @bcity = 1 
				SET @tcity =  @trgupValue 
			END

		IF @FieldName = 'STATE'
			BEGIN
				SET @bstate = 1 
				SET @tstate = @trgupValue 
			END

		IF @FieldName = 'ZIP'
			BEGIN
				SET @bzip = 1 
				SET @tzip = @trgupValue 
			END

		IF @FieldName = 'HOMEPHONE'
			BEGIN
				SET @bHomePhone = 1 
				SET @tHomePhone  = @trgupValue 
			END

		IF @FieldName = 'WORKPHONE'
			BEGIN
				SET @bworkPhone = 1 
				SET @tworkPhone = @trgupValue 
			END

		IF @FieldName = 'CELLULARPHONE'
			BEGIN
				SET @bcellularPhone = 1 
				SET @tcellularPhone = @trgupValue 
			END

		IF @FieldName = 'FAX'
			BEGIN
				SET @bfax = 1 
				SET @tfax = @trgupValue 
			END

		IF @FieldName = 'EMAIL'
			BEGIN
				SET @bemail = 1 
				SET @temail = @trgupValue 
			END

		IF @FieldName = 'EECLASSID'
			BEGIN
				SET @beClassID = 1 
				SET @teClassID = @trgupValue 
			END

		IF @FieldName = 'EEPERSONSTATUSID'
			BEGIN
				SET @bePersonStatusID = 1 
				SET @tePersonStatusID = @trgupValue 
			END

		IF @FieldName = 'HIREDATE'
			BEGIN
				SET @bHireDate = 1 
				SET @tHireDate  = @trgupValue 
			END

		IF @FieldName = 'ADJUSTEDHIREDATE'
			BEGIN
				SET @bAdjustedHireDate = 1 
				SET @tAdjustedHireDate = @trgupValue 
			END

		IF @FieldName = 'TERMINATIONDATE'
			BEGIN
				SET @bTerminationDate = 1 
				SET @tTerminationDate  = @trgupValue 
			END

		IF @FieldName = 'LASTTERMINATIONDATE'
			BEGIN
				SET @bLastTerminationDate = 1 
				SET @tLastTerminationDate = @trgupValue 
			END

		IF @FieldName = 'RETIREMENTDATE'
			BEGIN
				SET @bRetirementDate = 1 
				SET @tRetirementDate = @trgupValue 
			END

		IF @FieldName = 'LEAVEOFABSENCEDATE'
			BEGIN
				SET @bLeaveofAbsenceDate = 1 
				SET @tLeaveofAbsenceDate = @trgupValue 
			END

		IF @FieldName = 'DEATHDATE'
			BEGIN
				SET @bDeathDate = 1 
				SET @tDeathDate = @trgupValue 
			END

		IF @FieldName = 'CLASSDATE'
			BEGIN
				SET @bClassDate = 1 
				SET @tClassDate = @trgupValue 
			END

		IF @FieldName = 'USERNAME'
			BEGIN
				SET @bUserName = 1 
				SET @tUserName = @trgupValue 
			END

		IF @FieldName = 'LOGONID'
			BEGIN
				SET @bLogonID = 1 
				SET @tLogonID =  @trgupValue 
			END

		IF @FieldName = 'NBOFPAYCHECKS'
			BEGIN
				SET @bNbOfPayChecks = 1 
				SET  @tNbOfPayChecks = @trgupValue 
			END

		IF @FieldName = 'EMPLOYERKEY'
			BEGIN
				SET @bEmployerKey = 1 
				SET @tEmployerKey = @trgupValue 
			END

		IF @FieldName = 'ORGFIELD1ID'
			BEGIN
				SET @bOrgField1ID = 1 
				SET @tOrgField1ID = @trgupValue 
			END

		IF @FieldName = 'ORGFIELD2ID'
			BEGIN
				SET @bOrgField2ID = 1 
				SET @tOrgField2ID = @trgupValue 
			END

		IF @FieldName = 'ORGFIELD3ID'
			BEGIN
				SET @bOrgField3ID = 1 
				SET @tOrgField3ID = @trgupValue 
			END

		IF @FieldName = 'ORGFIELD4ID'
			BEGIN
				SET @bOrgField4ID = 1 
				SET @tOrgField4ID = @trgupValue 
			END

		IF @FieldName = 'ORGFIELD5ID'
			BEGIN
				SET @bOrgField5ID = 1 
				SET @tOrgField5ID = @trgupValue  
			END

		IF @FieldName = 'ORGFIELD6ID'
			BEGIN
				SET @bOrgField6ID = 1 
				SET @tOrgField6ID = @trgupValue  
			END

		IF @FieldName = 'ORGFIELD7ID'
			BEGIN
				SET @bOrgField7ID = 1 
				SET @tOrgField7ID = @trgupValue  
			END

		IF @FieldName = 'ORGFIELD8ID'
			BEGIN
				SET @bOrgField8ID = 1 
				SET @tOrgField8ID = @trgupValue  
			END

		IF @FieldName = 'ORGFIELD9ID'
			BEGIN
				SET @bOrgField9ID = 1 
				SET @tOrgField9ID = @trgupValue  
			END

		IF @FieldName = 'SALARY1VALUE' 
			BEGIN
				SET @bSalary1Value = 1 
				SET @tSalary1Value = @trgupValue  
			END

		IF @FieldName = 'SALARY2VALUE'
			BEGIN
				SET @bSalary2Value = 1 
				SET @tSalary2Value = @trgupValue  
			END

		IF @FieldName = 'SALARY3VALUE'
			BEGIN
				SET @bSalary3Value = 1
				SET @tSalary3Value = @trgupValue  
			END

		IF @FieldName = 'ORGDATE1'
			BEGIN
				SET @bOrgDate1 = 1 
				SET @tOrgDate1 = @trgupValue  
			END

		IF @FieldName = 'ORGDATE2'
			BEGIN
				SET @bOrgDate2 = 1 
				SET @tOrgDate2 = @trgupValue  
			END

		IF @FieldName = 'ORGDATE3'
			BEGIN
				SET @bOrgDate3 = 1 
				SET @tOrgDate3 = @trgupValue  
			END

		IF @FieldName = 'ORGDATE4'
			BEGIN
				SET @bOrgDate4 = 1 
				SET @tOrgDate4 = @trgupValue  
			END

		IF @FieldName = 'ORGDATE5'
			BEGIN
				SET @bOrgDate5 = 1  
				SET @tOrgDate5 = @trgupValue  
			END

		IF @FieldName = 'UPDATENUM'
			BEGIN
				SET @bupdateNum = 1 
				SET @tupdateNum = @trgupValue  
			END

		IF @FieldName = 'COBRAFLAG'
			BEGIN
				SET @bCOBRAFlag = 1 
				SET @ttCOBRAFlag = @trgupValue  
			END

		IF @FieldName = 'DATACHANGEDATE'
			BEGIN
				SET @bDataChangeDate = 1 
				SET  @tDataChangeDate = @trgupValue  
			END

		IF @FieldName = 'AUDITLOGONID'
			BEGIN
				SET  @bAuditLogonID = 1 
				SET @tAuditLogonID = @trgupValue  
			END

		FETCH NEXT FROM FieldName_Flag_Cursor into @FieldName, @trgupValue  
	END

-- Close Cursor --
CLOSE  FieldName_Flag_Cursor
DEALLOCATE FieldName_Flag_Cursor
PRINT '----- Close FieldName_Flag_Cursor -----'

-- Get the Linked Server Information from mapJobs and mapServerAddresses
SELECT 	@varDirection = Direction,
		@intSourceServerID = SourceServerAddressID,
		@intDestServerID = DestServerAddressID

FROM 	mapJobs

WHERE 	mapJobsID = @mapJobsID

IF UPPER(LTRIM(RTRIM(@varDirection))) = 'IN'
	SET @intServerID = @intDestServerID
ELSE
	SET @intServerID = @intSourceServerID

SELECT @varServerName = Servername, 
		@varDatabaseName = DatabaseName, 
		@varUserName = UserName, 
		@varPassword = Password, 
		@intCurrentDatabase = CurrentDatabase

FROM 	mapServerAddresses 

WHERE 	mapServerAddressesID = @intServerID

-- If we are not inside the current database
IF @intCurrentDatabase = 0 
	IF LEN(ISNULL(@varServerName, '')) > 0
		BEGIN
			/* Add the linked Server */
			EXEC @intReturnStatus = sp_utl_AddLinkServer @varServerName, @varUserName, @varPassword

			IF @intReturnStatus != 0 
				BEGIN
					SET @intErrNo  = 1

					GOTO ERRHANDLER
				END
			
			PRINT '----- Add LinkedServer -----'
		END
	ELSE
		BEGIN
			SET @intErrNo  = 2

			GOTO ERRHANDLER
		END
	

-- Fetches the records from the table persons
SET @nvarSql = 'DECLARE Verify_Cursor CURSOR FOR' + char(13)
SET @nvarSql = @nvarSql + 'SELECT *' + char(13)

IF @intCurrentDatabase = 0
	SET @nvarSql = @nvarSql + 'FROM [' + @varServerName + '].[' + @varDatabaseName + '].[dbo].[Persons] PC RIGHT OUTER JOIN [dbo].[Persons] P' + char(13)
ELSE
	-- HTB
	-- For testing purpose on my box
	SET @nvarSql = @nvarSql + 'FROM [dbo].[CampusPersons] PC RIGHT OUTER JOIN [dbo].[Persons] P' + char(13)
	
SET @nvarSql = @nvarSql + 'ON LTRIM(RTRIM(PC.SSN)) = LTRIM(RTRIM(P.SSN))' + char(13)
SET @nvarSql = @nvarSql + 'WHERE P.mapJobsID = ' + CONVERT(varchar(30), @mapJobsId) + char(13)
SET @nvarSql = @nvarSql + 'ORDER BY P.SSN'

PRINT @nvarSql

EXEC(@nvarSql)

OPEN Verify_Cursor

PRINT '----- Open Verify_Cursor -----'

FETCH NEXT FROM Verify_Cursor into  
	@intPersonsID, 
	@intEmployersLocationID, @inteeSalutationID, @vFirstName, @vMiddleName, @vLastName, 
	@inteeGenderID, @cSSN, @cTaxID, @sdtDateOfBirth, @inteeMaritalStatusID, @vTitle, @vAddress, 
	@vAddress2, @vcity, @cstate, @vzip, @cHomePhone, @cworkPhone, @ccellularPhone, @cfax, 
	@vemail, @inteeClassID, @inteePersonStatusID, @sHireDate, @sAdjustedHireDate, 
	@sTerminationDate, @sLastTerminationDate, @sRetirementDate, @sLeaveofAbsenceDate, 
	@sDeathDate, @sClassDate, @vUserName, @intLogonID, @fNbOfPayChecks, @vEmployerKey, 
	@intOrgField1ID, @intOrgField2ID, @intOrgField3ID, @intOrgField4ID, @intOrgField5ID, 
	@intOrgField6ID, @intOrgField7ID, @intOrgField8ID, @intOrgField9ID, @mSalary1Value, 
	@mSalary2Value, @mSalary3Value, @sOrgDate1, @sOrgDate2, @sOrgDate3, @sOrgDate4, 
	@sOrgDate5, @mupdateNum, @tCOBRAFlag, @rDataChangeDate, @intAuditLogonID,
	@inteMapEmployersID, @inteMapJobsID, @inteMapFileLoadLogID, 
	
	@intPersonsID1, 
	@intEmployersLocationID1, @inteeSalutationID1, @vFirstName1, @vMiddleName1, @vLastName1, 
	@inteeGenderID1, @cSSN1, @cTaxID1, @sdtDateOfBirth1, @inteeMaritalStatusID1, @vTitle1, 
	@vAddress1, @vAddress21, @vcity1, @cstate1, @vzip1,	@cHomePhone1, @cworkPhone1, 
	@ccellularPhone1, @cfax1, @vemail1, @inteeClassID1, @inteePersonStatusID1, @sHireDate1,             
	@sAdjustedHireDate1, @sTerminationDate1, @sLastTerminationDate1, @sRetirementDate1, 
	@sLeaveofAbsenceDate1, @sDeathDate1, @sClassDate1, @vUserName1, @intLogonID1, 
	@fNbOfPayChecks1, @vEmployerKey1, @intOrgField1ID1, @intOrgField2ID1, @intOrgField3ID1, 
	@intOrgField4ID1, @intOrgField5ID1, @intOrgField6ID1, @intOrgField7ID1, @intOrgField8ID1, 
	@intOrgField9ID1, @mSalary1Value1, @mSalary2Value1, @mSalary3Value1, @sOrgDate11, 
	@sOrgDate21, @sOrgDate31, @sOrgDate41, @sOrgDate51, @mupdateNum1, @tCOBRAFlag1,
	@rDataChangeDate1, @intAuditLogonID1, 
	@inteMapEmployersID1, @inteMapJobsID1, @inteMapFileLoadLogID1, @intCampusPersonsID1, @cChangeFlag1

-- SET @fMaxRec = 100	

WHILE @@FETCH_STATUS = 0
 	BEGIN
		PRINT 'Start WHILE LOOP'
		
		BEGIN TRANSACTION Verify_Trans

		SET @TypeOfTrans = 'N'

		-- Round certain numeric fields to 2 decimals
		SET @mSalary1Value = ROUND(ISNULL(@mSalary1Value, 0), 2)
		SET @mSalary2Value = ROUND(ISNULL(@mSalary2Value, 0), 2)
		SET @mSalary3Value = ROUND(ISNULL(@mSalary3Value, 0), 2)
		
		SET @mSalary1Value1 = ROUND(ISNULL(@mSalary1Value1, 0), 2)
		SET @mSalary2Value1 = ROUND(ISNULL(@mSalary2Value1, 0), 2)
		SET @mSalary3Value1 = ROUND(ISNULL(@mSalary3Value1, 0), 2)
		
		-- Person's Social Security Number from Mapper & Campus does not matched
		-- Insert a new record
		IF ISNULL(@cSSN, '') <> ISNULL(@cSSN1, '')
			BEGIN
				PRINT 'IN beginning of insert ' + ISNULL(@cSSN, '') + ' <> ' + ISNULL(@cSSN1, '')
				
				-- to get the highest person id from person(campus)
				SET @nvarSql = 'DECLARE GetMaxPersonId CURSOR FOR'  + char(10) + char(13)
				
				IF @intCurrentDatabase = 0
					SET @nvarSql = @nvarSql + 'SELECT max(PersonsID) FROM [' + @varServerName + '].[' + @varDatabaseName + '].[dbo].[persons]'
				ELSE
					SET @nvarSql = @nvarSql + 'SELECT max(PersonsID) FROM [dbo].[CampusPersons]'

				PRINT @nvarSql

				EXEC(@nvarSql)

				-- Open Cursor
				OPEN  GetMaxPersonId 

				FETCH NEXT FROM GetMaxPersonId into @fMaxRec

				PRINT @fMaxRec

				-- Close Cursor
				CLOSE  GetMaxPersonId
				DEALLOCATE GetMaxPersonId

				-- Increment Max Person Id by one
				SET @fMaxRec = @fMaxRec + 1 
				SET @intPersonsID1 =  @fMaxRec

				--IF  @intPersonsID1 = 86395 

				SET @nvarSql1 = ''

				--PRINT 'HERE'
				--[DEVELOPMENT].[eemapperv2].[dbo].[persons]
				--[64.168.228.216].[eelife_v2].[dbo].[persons]

				-- Build Insert statement
				-- SET @nvarSql1 = 'INSERT INTO [DEVELOPMENT].[eemapperv2].[dbo].[persons]  VALUES(' + CONVERT(varchar(30), @intPersonsID1) + ', ' + CONVERT(varchar(30), @intEmployersLocationID1)  + ', ' + CONVERT(VARCHAR(20),ISNULL(@inteeSalutationID1, 0))  + ', ' +
				IF @intCurrentDatabase = 0
					SET @nvarSql1 = 'INSERT INTO [' + @varServerName + '].[' + @varDatabaseName + '].[dbo].[persons]' + char(10) + char(13)
				ELSE
					SET @nvarSql1 = 'INSERT INTO [dbo].[CampusPersons]' + char(10) + char(13)
				
				SET @nvarSql1 = @nvarSql1 + 'VALUES(' + CONVERT(varchar(30), @intPersonsID1) + ', ' 
				SET @nvarSql1 = @nvarSql1 + CONVERT(varchar(30), @intEmployersLocationID1) + ', ' 
				SET @nvarSql1 = @nvarSql1 + CONVERT(VARCHAR(20), ISNULL(@inteeSalutationID1, 0)) + ', ' 

				-- Need to replace single quote (') in FirstName field with two single quotes ('') so the SQL string will be legal
				SET @nvarSql1 = @nvarSql1 +	"'" + LTRIM(RTRIM(REPLACE(@vFirstName1, "'", "''"))) + "'"  + ', ' 
				SET @nvarSql1 = @nvarSql1 + "'" + LTRIM(RTRIM(ISNULL(@vMiddleName1, ''))) + "'" + ', ' 

				-- Need to replace single quote (') in LastName field with two single quotes ('') so the SQL string will be legal
				SET @nvarSql1 = @nvarSql1 + "'" + LTRIM(RTRIM(REPLACE(@vLastName1, "'", "''"))) + "'" + ', ' 
				SET @nvarSql1 = @nvarSql1 + CONVERT(varchar(30), ISNULL(@inteeGenderID1, 0)) + ', ' 
				SET @nvarSql1 = @nvarSql1 + "'" + LTRIM(RTRIM(@cSSN1)) + "'" + ', '  
				SET @nvarSql1 = @nvarSql1 + "'" + LTRIM(RTRIM(ISNULL(@cTaxID1, ''))) + "'" + ', ' 
				SET @nvarSql1 = @nvarSql1 + "'" + CONVERT(varchar(30), LTRIM(RTRIM(@sdtDateOfBirth1))) + "'"  + ', ' 
				SET @nvarSql1 = @nvarSql1 + CONVERT(varchar(30), @inteeMaritalStatusID1) + ', ' 
				SET @nvarSql1 = @nvarSql1 + "'" + LTRIM(RTRIM(ISNULL(@vTitle1, '')))  + "'" + ', ' 

				-- Need to replace single quote (') in Address1 field with two single quotes ('') so the SQL string will be legal
				SET @nvarSql1 = @nvarSql1 + "'" + LTRIM(RTRIM(REPLACE(@vAddress1, "'", "''"))) + "'"  + ', ' 
				-- Need to replace single quote (') in Address2 field with two single quotes ('') so the SQL string will be legal
				SET @nvarSql1 = @nvarSql1 + "'" + LTRIM(RTRIM(ISNULL(REPLACE(@vAddress21, "'", "''"), ''))) + "'"  + ', ' 

				SET @nvarSql1 = @nvarSql1 + "'" + LTRIM(RTRIM(@vcity1)) + "'" + ', ' 
				SET @nvarSql1 = @nvarSql1 + "'" + LTRIM(RTRIM(@cstate1)) + "'" + ', '  
				SET @nvarSql1 = @nvarSql1 + "'" + LTRIM(RTRIM(@vzip1)) + "'" + ', ' 
				SET @nvarSql1 = @nvarSql1 + "'" + LTRIM(RTRIM(ISNULL(@cHomePhone1, ''))) + "'" + ', ' 
				SET @nvarSql1 = @nvarSql1 + "'" + LTRIM(RTRIM(ISNULL(@cworkPhone1, ''))) + "'" + ', ' 
				SET @nvarSql1 = @nvarSql1 + "'" + LTRIM(RTRIM(ISNULL(@ccellularPhone1, ''))) + "'" + ', ' 
				SET @nvarSql1 = @nvarSql1 + "'" + LTRIM(RTRIM(ISNULL(@cfax1, ''))) + "'" + ', ' 
				SET @nvarSql1 = @nvarSql1 + "'" + LTRIM(RTRIM(ISNULL(@vemail1, ''))) + "'"  + ', '  
				SET @nvarSql1 = @nvarSql1 + CONVERT(varchar(30), @inteeClassID1) + ', '
				SET @nvarSql1 = @nvarSql1 + CONVERT(varchar(30), ISNULL(@inteePersonStatusID1, 0)) + ', '
				SET @nvarSql1 = @nvarSql1 + "'" + LTRIM(RTRIM(CONVERT(varchar(30), @sHireDate1))) + "'" + ', '
				SET @nvarSql1 = @nvarSql1 + "'" + LTRIM(RTRIM(CONVERT(varchar(30), ISNULL(@sAdjustedHireDate1, '')))) + "'" + ', '  
				SET @nvarSql1 = @nvarSql1 + "'" + LTRIM(RTRIM(CONVERT(varchar(30), ISNULL(@sTerminationDate1, '')))) + "'" + ', '
				SET @nvarSql1 = @nvarSql1 + "'" + LTRIM(RTRIM(CONVERT(varchar(30), ISNULL(@sLastTerminationDate1, '')))) + "'"  + ', '
				SET @nvarSql1 = @nvarSql1 + "'" + LTRIM(RTRIM(CONVERT(varchar(30), ISNULL(@sRetirementDate1, '')))) + "'" + ', '
				SET @nvarSql1 = @nvarSql1 + "'" + LTRIM(RTRIM(CONVERT(varchar(30), ISNULL(@sLeaveofAbsenceDate1, '')))) + "'"  + ', '
				SET @nvarSql1 = @nvarSql1 + "'" + LTRIM(RTRIM(CONVERT(varchar(30), ISNULL(@sDeathDate1, '')))) + "'" + ', '
				SET @nvarSql1 = @nvarSql1 + "'" + LTRIM(RTRIM(CONVERT(varchar(30), ISNULL(@sClassDate1, '')))) + "'" + ', '
				SET @nvarSql1 = @nvarSql1 + "'" + LTRIM(RTRIM(ISNULL(@vUserName1, ''))) + "'" + ', '
				SET @nvarSql1 = @nvarSql1 + CONVERT(varchar(30), ISNULL(@intLogonID1, 0)) + ', '
				SET @nvarSql1 = @nvarSql1 + CONVERT(varchar(30), @fNbOfPayChecks1) + ', '
				SET @nvarSql1 = @nvarSql1 + "'" + LTRIM(RTRIM(ISNULL(@vEmployerKey1, ''))) + "'" + ', '
				SET @nvarSql1 = @nvarSql1 + CONVERT(varchar(30), ISNULL(@intOrgField1ID1, 0)) + ', '
				SET @nvarSql1 = @nvarSql1 + CONVERT(varchar(30), ISNULL(@intOrgField2ID1, 0)) + ', '
				SET @nvarSql1 = @nvarSql1 + CONVERT(varchar(30), ISNULL(@intOrgField3ID1, 0)) + ', '
				SET @nvarSql1 = @nvarSql1 + CONVERT(varchar(30), ISNULL(@intOrgField4ID1, 0)) + ', '
				SET @nvarSql1 = @nvarSql1 + CONVERT(varchar(30), ISNULL(@intOrgField5ID1, 0)) + ', '
				SET @nvarSql1 = @nvarSql1 + CONVERT(varchar(30), ISNULL(@intOrgField6ID1, 0)) + ', '
				SET @nvarSql1 = @nvarSql1 + CONVERT(varchar(30), ISNULL(@intOrgField7ID1, 0)) + ', '
				SET @nvarSql1 = @nvarSql1 + CONVERT(varchar(30), ISNULL(@intOrgField8ID1, 0)) + ', '
				SET @nvarSql1 = @nvarSql1 + CONVERT(varchar(30), ISNULL(@intOrgField9ID1, 0)) + ', '
				SET @nvarSql1 = @nvarSql1 + CONVERT(varchar(30), ISNULL(@mSalary1Value1, 0)) + ', '
				SET @nvarSql1 = @nvarSql1 + CONVERT(varchar(30), ISNULL(@mSalary2Value1, 0)) + ', '
				SET @nvarSql1 = @nvarSql1 + CONVERT(varchar(30), ISNULL(@mSalary3Value1, 0)) + ', '
				SET @nvarSql1 = @nvarSql1 + "'" + LTRIM(RTRIM(CONVERT(varchar(30), ISNULL(@sOrgDate11, '')))) + "'" + ', '
				SET @nvarSql1 = @nvarSql1 + "'" + LTRIM(RTRIM(CONVERT(varchar(30), ISNULL(@sOrgDate21, '')))) + "'" + ', '
				SET @nvarSql1 = @nvarSql1 + "'" + LTRIM(RTRIM(CONVERT(varchar(30), ISNULL(@sOrgDate31, '')))) + "'" + ', '
				SET @nvarSql1 = @nvarSql1 + "'" + LTRIM(RTRIM(CONVERT(varchar(30), ISNULL(@sOrgDate41, '')))) + "'" + ', '
				SET @nvarSql1 = @nvarSql1 + "'" + LTRIM(RTRIM(CONVERT(varchar(30), ISNULL(@sOrgDate51, ''))))  + "'" + ', '
				SET @nvarSql1 = @nvarSql1 + CONVERT(varchar(30), ISNULL(@mupdateNum1, 0)) + ', '
				SET @nvarSql1 = @nvarSql1 + CONVERT(varchar(30), ISNULL(@tCOBRAFlag1, 0)) + ', '
				SET @nvarSql1 = @nvarSql1 + "'" + RTRIM(LTRIM(CONVERT(varchar(30), @rDataChangeDate1))) + "'" + ', '
				SET @nvarSql1 = @nvarSql1 + CONVERT(varchar(30), ISNULL(@intAuditLogonID1, 0)) + ', ' 
				SET @nvarSql1 = @nvarSql1 + CONVERT(varchar(30), ISNULL(@inteMapEmployersID1, 0)) + ', '  
				SET @nvarSql1 = @nvarSql1 + CONVERT(varchar(30), ISNULL(@inteMapJobsID1, 0)) + ', '  
				SET @nvarSql1 = @nvarSql1 + CONVERT(varchar(30), ISNULL(@inteMapFileLoadLogID1, 0)) + ')'  

				-- "'" + RTRIM(LTRIM(CONVERT(varchar(30), @rDataChangeDate1))) + "'" 

				--IF @intPersonsID1= 86395 
				--BEGIN
				-- PRINT  @intPersonsID1
				
				-- SET NOCOUNT OFF

				PRINT @nvarSql1
				
				-- Execute Insert statement
				EXEC sp_executesql @nvarSql1 
				
				IF @@ERROR != 0 
					BEGIN
						-- PRINT  @intPersonsID1
						-- PRINT @nvarSql1
						
						ROLLBACK TRANSACTION Verify_Trans

						CLOSE  Verify_Cursor

						DEALLOCATE Verify_Cursor
						
						SET @intErrNo  = 3
						
						GOTO ERRHANDLER
					END

				SET @TypeOfTrans = 'I'
				
				-- SET NOCOUNT ON
				--end
				
			END   

		-- Person's Social Security Number from Mapper & Campus matched
		-- Update existing record
    	ELSE
			BEGIN
				PRINT 'UPDATING ' + @cSSN + ' .. ' + @cSSN1
				
				PRINT 'START comparision'
				
				-- Initialize variables
				SET @TestUpdate = 0
				SET @nvarSql = ''

				-- If a field has changed
				--		1) Build FieldName = Value string so that we can use it in the update 
				--			statement later.
				--		2) Increment the @TestUpdate value by that field's trigger update value
				
				IF @intPersonsID <> @intPersonsID1 AND @bPersonsID = 1
					BEGIN
						SET @nvarSql = @nvarSql + ' PersonsID = ' + CONVERT(varchar(30), @intPersonsID1) + ', ' 
						SET @TestUpdate = @TestUpdate + @tPersonsID
					END

				IF @intEmployersLocationID <> @intEmployersLocationID1 AND @bEmployersLocationID = 1
					BEGIN
						SET @nvarSql = @nvarSql + ' EmployersLocationID = ' + CONVERT(varchar(30), @intEmployersLocationID1) + ', '
						SET @TestUpdate = @TestUpdate + @tEmployersLocationID
					END

				IF  ISNULL(@inteeSalutationID, 0) <> ISNULL(@inteeSalutationID1, 0) AND @beeSalutationID = 1
					BEGIN
					 	SET @nvarSql = @nvarSql + ' eeSalutationID = ' + CONVERT(varchar(30), ISNULL(@inteeSalutationID1, 0)) + ', '
					 	SET @TestUpdate = @TestUpdate + @teeSalutationID 
					END

				IF LTRIM(RTRIM(@vFirstName)) <> LTRIM(RTRIM(@vFirstName1)) AND @bFirstName = 1
					BEGIN	
						-- Need to replace single quote (') in FirstName field with two single quotes ('') so the SQL string will be legal
						SET @nvarSql = @nvarSql + ' FirstName = ' + "'" + LTRIM(RTRIM(REPLACE(@vFirstName1, "'", "''"))) + "'" + ', '
						SET @TestUpdate = @TestUpdate + @tFirstName
					END

				IF LTRIM(RTRIM(ISNULL(@vMiddleName, ''))) <> LTRIM(RTRIM(ISNULL(@vMiddleName1, ''))) AND @bMiddleName = 1
					BEGIN
					 	SET @nvarSql = @nvarSql + ' MiddleName = ' + "'" + LTRIM(RTRIM(ISNULL(@vMiddleName1, ''))) + "'" + ', '
					 	SET @TestUpdate = @TestUpdate + @tMiddleName
					END

			   	IF LTRIM(RTRIM(@vLastName)) <> LTRIM(RTRIM(@vLastName1)) AND @bLastName = 1
					BEGIN
						-- Need to replace single quote (') in LastName field with two single quotes ('') so the SQL string will be legal
						SET @nvarSql = @nvarSql + ' LastName = ' + "'" + LTRIM(RTRIM(REPLACE(@vLastName1, "'", "''"))) + "'" + ', '
						SET @TestUpdate = @TestUpdate + @tLastName
					END

				IF  ISNULL(@inteeGenderID, 0) <> ISNULL(@inteeGenderID1, 0) AND @beGenderID = 1
					BEGIN
						SET @nvarSql = @nvarSql + ' eeGenderID = ' + CONVERT(varchar(30), ISNULL(@inteeGenderID1, 0)) + ', '
						SET @TestUpdate = @TestUpdate + @teGenderID
					END

				IF  LTRIM(RTRIM(ISNULL(@cTaxID, ''))) <> LTRIM(RTRIM(ISNULL(@cTaxID1, ''))) AND @bTaxID = 1
					BEGIN
						 SET @nvarSql = @nvarSql + ' TaxID = ' + "'" + LTRIM(RTRIM(ISNULL(@cTaxID1, ''))) + "'" + ', '
						 SET @TestUpdate = @TestUpdate + @tTaxID
					END

				IF LTRIM(RTRIM(@sdtDateOfBirth)) <> LTRIM(RTRIM(@sdtDateOfBirth1)) AND @bdtDateOfBirth = 1
					BEGIN
					 	SET @nvarSql = @nvarSql + ' DateOfBirth = ' + "'" + LTRIM(RTRIM(@sdtDateOfBirth1)) + "'" + ', '
					 	SET @TestUpdate = @TestUpdate + @tdtDateOfBirth
					END

				IF @inteeMaritalStatusID <> @inteeMaritalStatusID1 AND @beMaritalStatusID = 1
					BEGIN
					 	SET @nvarSql = @nvarSql + ' eeMaritalStatusID = ' + CONVERT(varchar(30), @inteeMaritalStatusID1) + ', '
					 	SET @TestUpdate = @TestUpdate + @teMaritalStatusID
					END

				IF LTRIM(RTRIM(ISNULL(@vTitle, ''))) <> LTRIM(RTRIM(ISNULL(@vTitle1, ''))) AND @bTitle = 1
					BEGIN
					 	SET @nvarSql = @nvarSql + ' Title = ' + "'" + LTRIM(RTRIM(ISNULL(@vTitle1, ''))) + "'" + ', '
					 	SET @TestUpdate = @TestUpdate + @tTitle
					END

				IF  LTRIM(RTRIM(@vAddress)) <> LTRIM(RTRIM(@vAddress1)) AND @bAddress = 1
					BEGIN
						-- Need to replace single quote (') in FirstName field with two single quotes ('') so the SQL string will be legal
					 	SET @nvarSql = @nvarSql + ' Address  = ' + "'" + LTRIM(RTRIM(REPLACE(@vAddress1, "'", "''"))) + "'" + ', '
					 	SET @TestUpdate = @TestUpdate + @tAddress
					END

				IF LTRIM(RTRIM(ISNULL(@vAddress2, ''))) <> LTRIM(RTRIM(ISNULL(@vAddress21, ''))) AND @bAddress2 = 1
					BEGIN
						-- Need to replace single quote (') in FirstName field with two single quotes ('') so the SQL string will be legal
					 	SET @nvarSql = @nvarSql + ' Address2 = ' + "'" + LTRIM(RTRIM(ISNULL(REPLACE(@vAddress21, "'", "''"), ''))) + "'" + ', '
					 	SET @TestUpdate = @TestUpdate + @tAddress2
					END

				IF LTRIM(RTRIM(@vcity)) <> LTRIM(RTRIM(@vcity1)) AND @bcity = 1
					BEGIN
						SET @nvarSql = @nvarSql + ' city = ' + "'" + LTRIM(RTRIM(@vcity1)) + "'" + ', '
						SET @TestUpdate = @TestUpdate + @tcity 
					END

				IF LTRIM(RTRIM(@cstate)) <> LTRIM(RTRIM(@cstate1)) AND @bstate = 1
					BEGIN
						SET @nvarSql = @nvarSql + ' state = ' + "'" + LTRIM(RTRIM(@cstate1)) + "'" + ', '
						SET @TestUpdate = @TestUpdate + @tstate
					END

				IF LTRIM(RTRIM(@vzip)) <> LTRIM(RTRIM(@vzip1)) AND @bzip = 1
					BEGIN
						SET @nvarSql = @nvarSql + ' zip = ' + "'" + LTRIM(RTRIM(@vzip1)) + "'" + ', '
						SET @TestUpdate = @TestUpdate + @tzip
					END

				IF LTRIM(RTRIM(ISNULL(@cHomePhone, ''))) <> LTRIM(RTRIM(ISNULL(@cHomePhone1, ''))) AND @bHomePhone = 1
					BEGIN
						SET @nvarSql = @nvarSql + ' HomePhone = ' + "'" + LTRIM(RTRIM(ISNULL(@cHomePhone1, ''))) + "'" + ', '
						SET @TestUpdate = @TestUpdate + @tHomePhone
					END

				IF LTRIM(RTRIM(ISNULL(@cworkPhone, ''))) <> LTRIM(RTRIM(ISNULL(@cworkPhone1, ''))) AND @bworkPhone = 1
					BEGIN
						SET @nvarSql = @nvarSql + ' workPhone = ' + "'" + LTRIM(RTRIM(ISNULL(@cworkPhone1, ''))) + "'" + ', '
						SET @TestUpdate = @TestUpdate + @tworkPhone
					END

				IF LTRIM(RTRIM(ISNULL(@ccellularPhone, ''))) <> LTRIM(RTRIM(ISNULL(@ccellularPhone1, ''))) AND @bcellularPhone = 1
					BEGIN
						SET @nvarSql = @nvarSql + ' cellularPhone = ' + "'" + LTRIM(RTRIM(ISNULL(@ccellularPhone1, ''))) + "'" + ', '
						SET @TestUpdate = @TestUpdate + @tcellularPhone
					END

				IF LTRIM(RTRIM(ISNULL(@cfax, ''))) <> LTRIM(RTRIM(ISNULL(@cfax1, ''))) AND @bfax = 1
					BEGIN
						SET @nvarSql = @nvarSql + ' fax = ' + "'" + LTRIM(RTRIM(ISNULL(@cfax1, ''))) + "'" + ', '
						SET @TestUpdate = @TestUpdate + @tfax
					END

				IF LTRIM(RTRIM(ISNULL(@vemail, ''))) <> LTRIM(RTRIM(ISNULL(@vemail1, ''))) AND @bemail = 1
					BEGIN
						SET @nvarSql = @nvarSql + ' email = ' + "'" + LTRIM(RTRIM(ISNULL(@vemail1, ''))) + "'" + ', '
						SET @TestUpdate = @TestUpdate + @temail 
					END

				IF @inteeClassID <> @inteeClassID1 AND @beClassID = 1
					BEGIN
						SET @nvarSql = @nvarSql + ' eeClassID = ' + CONVERT(varchar(30), @inteeClassID1) + ', '
						SET @TestUpdate = @TestUpdate + @teClassID
					END

				IF  ISNULL(@inteePersonStatusID, 0) <> ISNULL(@inteePersonStatusID1, 0) AND @bePersonStatusID = 1
					BEGIN
						SET @nvarSql = @nvarSql + ' eePersonStatusID = ' + CONVERT(varchar(30), ISNULL(@inteePersonStatusID1, 0)) + ', '
						SET @TestUpdate = @TestUpdate + @tePersonStatusID
					END

				IF  @sHireDate <> @sHireDate1 AND @bHireDate = 1
					BEGIN
						SET @nvarSql = @nvarSql + ' HireDate = ' + "'" + LTRIM(RTRIM(@sHireDate1)) + "'" + ', '
						SET @TestUpdate = @TestUpdate + @tHireDate
					END

				IF  ISNULL(@sAdjustedHireDate, '') <> ISNULL(@sAdjustedHireDate1, '') AND @bAdjustedHireDate = 1
					BEGIN
						SET @nvarSql = @nvarSql + ' AdjustedHireDate = ' + "'" + LTRIM(RTRIM(ISNULL(@sAdjustedHireDate1, ''))) + "'" + ', '
						SET @TestUpdate = @TestUpdate + @tAdjustedHireDate 
					END

				IF  ISNULL(@sTerminationDate, '') <> ISNULL(@sTerminationDate1, '') AND @bTerminationDate = 1
					BEGIN
						SET @nvarSql = @nvarSql + ' TerminationDate = ' + "'" + LTRIM(RTRIM(ISNULL(@sTerminationDate1, ''))) + "'" + ', '
						SET @TestUpdate = @TestUpdate + @tTerminationDate
					END

				IF  ISNULL(@sLastTerminationDate, '') <> ISNULL(@sLastTerminationDate1, '') AND @bLastTerminationDate = 1
					BEGIN
						SET  @nvarSql = @nvarSql + ' LastTerminationDate = ' + "'" + LTRIM(RTRIM(ISNULL(@sLastTerminationDate1, ''))) + "'" + ', '
						SET @TestUpdate = @TestUpdate + @tLastTerminationDate
					END

				IF  ISNULL(@sRetirementDate, '') <> ISNULL(@sRetirementDate1, '') AND @bRetirementDate = 1
					BEGIN
						SET @nvarSql = @nvarSql + ' RetirementDate = ' + ISNULL(@sRetirementDate1, '') + ', '
						SET @TestUpdate = @TestUpdate + @tRetirementDate
					END

				IF  ISNULL(@sLeaveofAbsenceDate, '') <> ISNULL(@sLeaveofAbsenceDate1, '') AND @bLeaveofAbsenceDate = 1
					BEGIN
						SET @nvarSql = @nvarSql + ' LeaveofAbsenceDate = ' + "'" + LTRIM(RTRIM(ISNULL(@sLeaveofAbsenceDate1, ''))) + "'" + ', '
						SET @TestUpdate = @TestUpdate + @tLeaveofAbsenceDate
					END

				IF  ISNULL(@sDeathDate, '') <> ISNULL(@sDeathDate1, '') AND @bDeathDate = 1
					BEGIN
						SET @nvarSql = @nvarSql + ' DeathDate = ' + ISNULL(@sDeathDate1, '') + ', '
						SET @TestUpdate = @TestUpdate + @tDeathDate
					END

				IF  ISNULL(@sClassDate, '') <> ISNULL(@sClassDate1, '') AND @bClassDate = 1
					BEGIN
						SET @nvarSql = @nvarSql + ' ClassDate = ' +  ISNULL(@sClassDate1, '') + ', '
						SET @TestUpdate = @TestUpdate + @tClassDate
					END

				IF LTRIM(RTRIM(ISNULL(@vUserName, ''))) <> LTRIM(RTRIM(ISNULL(@vUserName1, ''))) AND @bUserName = 1
					BEGIN
						SET @nvarSql = @nvarSql + ' UserName = ' + "'" + LTRIM(RTRIM(ISNULL(@vUserName1, '') )) + "'" + ', '
						SET @TestUpdate = @TestUpdate + @tUserName
					END

				IF  ISNULL(@intLogonID, 0) <> ISNULL(@intLogonID1, 0) AND @bLogonID = 1
					BEGIN
						SET @nvarSql = @nvarSql + ' LogonID = ' + CONVERT(varchar(30), ISNULL(@intLogonID1, 0)) + ', '
						SET @TestUpdate = @TestUpdate + @tLogonID
					END

				IF @fNbOfPayChecks <> @fNbOfPayChecks1 AND @bNbOfPayChecks = 1
					BEGIN
						SET @nvarSql = @nvarSql + ' NbOfPayChecks = ' + CONVERT(varchar(30), @fNbOfPayChecks1) + ', '
						SET @TestUpdate = @TestUpdate + @tNbOfPayChecks
					END 

				IF LTRIM(RTRIM(ISNULL(@vEmployerKey, ''))) <> LTRIM(RTRIM(ISNULL(@vEmployerKey1, ''))) AND @bEmployerKey = 1
					BEGIN
						SET @nvarSql = @nvarSql + ' EmployerKey = ' + "'" + LTRIM(RTRIM(ISNULL(@vEmployerKey1, '') )) + "'"  + ', '
						SET @TestUpdate = @TestUpdate + @tEmployerKey
					END

				IF  ISNULL(@intOrgField1ID, 0) <> ISNULL(@intOrgField1ID1, 0) AND @bOrgField1ID = 1
					BEGIN
						SET @nvarSql = @nvarSql + ' OrgField1ID = ' + CONVERT(varchar(30), ISNULL(@intOrgField1ID1, 0)) + ', '
						SET @TestUpdate = @TestUpdate + @tOrgField1ID
					END

				IF  ISNULL(@intOrgField2ID, 0) <> ISNULL(@intOrgField2ID1, 0) AND @bOrgField2ID = 1
					BEGIN
						SET @nvarSql = @nvarSql + ' OrgField2ID = ' + CONVERT(varchar(30), ISNULL(@intOrgField2ID1, 0)) + ', '
						SET @TestUpdate = @TestUpdate + @tOrgField2ID
					END

				IF  ISNULL(@intOrgField3ID, 0) <> ISNULL(@intOrgField3ID1, 0) AND @bOrgField3ID = 1
					BEGIN
						SET @nvarSql = @nvarSql + ' OrgField3ID = ' + CONVERT(varchar(30), ISNULL(@intOrgField3ID1, 0)) + ', '
						SET @TestUpdate = @TestUpdate + @tOrgField3ID
					END

				IF  ISNULL(@intOrgField4ID, 0) <> ISNULL(@intOrgField4ID1, 0) AND @bOrgField4ID = 1
					BEGIN
						SET @nvarSql = @nvarSql + ' OrgField4ID = ' + CONVERT(varchar(30), ISNULL(@intOrgField4ID1, 0)) + ', '
						SET @TestUpdate = @TestUpdate + @tOrgField4ID
					END

				IF  ISNULL(@intOrgField5ID, 0) <> ISNULL(@intOrgField5ID1, 0) AND @bOrgField5ID = 1
					BEGIN
						SET @nvarSql = @nvarSql + ' OrgField5ID = ' + CONVERT(varchar(30), ISNULL(@intOrgField5ID1, 0)) + ', '
						SET @TestUpdate = @TestUpdate + @tOrgField5ID
					END

				IF  ISNULL(@intOrgField6ID, 0) <> ISNULL(@intOrgField6ID1, 0) AND @bOrgField6ID = 1
					BEGIN
						SET @nvarSql = @nvarSql + ' OrgField6ID = ' + CONVERT(varchar(30), ISNULL(@intOrgField6ID1, 0)) + ', '
						SET @TestUpdate = @TestUpdate + @tOrgField6ID
					END

				IF  ISNULL(@intOrgField7ID, 0) <> ISNULL(@intOrgField7ID1, 0) AND @bOrgField7ID = 1
					BEGIN
						SET @nvarSql = @nvarSql + ' OrgField7ID = ' + CONVERT(varchar(30), ISNULL(@intOrgField7ID1, 0)) + ', '
						SET @TestUpdate = @TestUpdate + @tOrgField7ID
					END

				IF  ISNULL(@intOrgField8ID, 0) <> ISNULL(@intOrgField8ID1, 0) AND @bOrgField8ID = 1
					BEGIN
						SET @nvarSql = @nvarSql + ' OrgField8ID = ' + CONVERT(varchar(30), ISNULL(@intOrgField8ID1, 0)) + ', '                                   
						SET @TestUpdate = @TestUpdate + @tOrgField8ID
					END

				IF  ISNULL(@intOrgField9ID, 0) <> ISNULL(@intOrgField9ID1, 0) AND @bOrgField9ID = 1
					BEGIN
						SET @nvarSql = @nvarSql + ' OrgField9ID = ' + CONVERT(varchar(30), ISNULL(@intOrgField9ID1, 0)) + ', '
						SET @TestUpdate = @TestUpdate + @tOrgField9ID 
					END

				IF  ISNULL(@mSalary1Value, 0) <> ISNULL(@mSalary1Value1, 0) AND @bSalary1Value = 1
					BEGIN
						SET @nvarSql = @nvarSql + ' Salary1Value = ' + CONVERT(varchar(30), ISNULL(@mSalary1Value1, 0)) + ', '
						SET @TestUpdate = @TestUpdate + @tSalary1Value
					END

				IF  ISNULL(@mSalary2Value, 0) <> ISNULL(@mSalary2Value1, 0) AND @bSalary2Value = 1
					BEGIN
						SET @nvarSql = @nvarSql + ' Salary2Value  = ' + CONVERT(varchar(30), ISNULL(@mSalary2Value1, 0)) + ', '
						SET @TestUpdate = @TestUpdate + @tSalary2Value 
					END

				IF  ISNULL(@mSalary3Value, 0) <> ISNULL(@mSalary3Value1, 0) AND @bSalary3Value = 1
					BEGIN
						SET @nvarSql = @nvarSql + ' Salary3Value = ' + CONVERT(varchar(30), ISNULL(@mSalary3Value1, 0)) + ', '
						SET @TestUpdate = @TestUpdate + @tSalary3Value
					END

				IF  ISNULL(@sOrgDate1, '') <> ISNULL(@sOrgDate11, '') AND @bOrgDate1 = 1
					BEGIN
						SET @nvarSql = @nvarSql + ' OrgDate1 = ' + "'" + LTRIM(RTRIM(ISNULL(@sOrgDate11, '') )) + "'"  + ', '
						SET @TestUpdate = @TestUpdate + @tOrgDate1
					END

				IF  ISNULL(@sOrgDate2, '') <> ISNULL(@sOrgDate21, '') AND @bOrgDate2 = 1
					BEGIN
						SET @nvarSql = @nvarSql + ' OrgDate2 = ' + "'" + LTRIM(RTRIM(ISNULL(@sOrgDate21, ''))) + "'"  + ', '
						SET @TestUpdate = @TestUpdate + @tOrgDate2
					END

				IF  ISNULL(@sOrgDate3, '') <> ISNULL(@sOrgDate31, '') AND @bOrgDate3 = 1
					BEGIN
						SET @nvarSql = @nvarSql + ' OrgDate3 = ' + "'" + LTRIM(RTRIM(ISNULL(@sOrgDate31, ''))) + "'"  + ', '
						SET @TestUpdate = @TestUpdate + @tOrgDate3
					END

				IF  ISNULL(@sOrgDate4, '') <> ISNULL(@sOrgDate41, '') AND @bOrgDate4 = 1
					BEGIN
						SET @nvarSql = @nvarSql + ' OrgDate4 = ' + "'" + LTRIM(RTRIM(ISNULL(@sOrgDate41, ''))) + "'" + ', '
						SET @TestUpdate = @TestUpdate + @tOrgDate4
					END

				IF  ISNULL(@sOrgDate5, '') <> ISNULL(@sOrgDate51, '') AND @bOrgDate5 = 1
					BEGIN
						SET @nvarSql = @nvarSql + ' OrgDate5 = ' + "'" + LTRIM(RTRIM(ISNULL(@sOrgDate51, ''))) + "'"  + ', '
						SET @TestUpdate = @TestUpdate + @tOrgDate5 
					END

				IF  ISNULL(@mupdateNum, 0) <> ISNULL(@mupdateNum1, 0) AND @bupdateNum = 1 
					BEGIN
						SET @nvarSql = @nvarSql + ' updateNum = ' + CONVERT(varchar(30), ISNULL(@mupdateNum1, 0)) + ', '
						SET @TestUpdate = @TestUpdate + @tupdateNum
					END

				IF  ISNULL(@tCOBRAFlag, 0) <> ISNULL(@tCOBRAFlag1, 0) AND @bCOBRAFlag = 1
					BEGIN
						SET @nvarSql = @nvarSql + ' COBRAFlag = ' + CONVERT(varchar(30), ISNULL(@tCOBRAFlag1, 0)) + ', '
						SET @TestUpdate = @TestUpdate + @ttCOBRAFlag
					END

				PRINT 'FINISH Comparision process !!!!!'

				-- IF @rDataChangeDate <> @rDataChangeDate1 AND @bDataChangeDate =
				-- SELECT @nvarSql = @nvarSql + 'SET DataChangeDate = ' + @rDataChangeDate1 + ', '
				-- SELECT @TestUpdate = @TestUpdate + @tDataChangeDate
				IF  ISNULL(@intAuditLogonID, 0) <> ISNULL(@intAuditLogonID1, 0) AND @bAuditLogonID = 1
					BEGIN
						SET @nvarSql = @nvarSql + ' AuditLogonID = ' + CONVERT(varchar(30), ISNULL(@intAuditLogonID1, 0)) 
						SET @TestUpdate = @TestUpdate + @tAuditLogonID     
					END

				-- Trim off blanks
				SET @nvarSql = LTRIM(RTRIM(@nvarSql))

				-- Remove trailing comma
				IF SUBSTRING(@nvarSql, LEN(@nvarSql), 1) =  ','
					BEGIN
						SET @nvarSql = SUBSTRING(@nvarSql, 1, LEN(@nvarSql) - 1)
					END

				PRINT 'Check for empty string'
				IF @nvarSql <> '' 
					BEGIN
						PRINT 'non empty string'
						
						IF @TestUpdate <> 0
							BEGIN
								-- Build the full update statement
								-- SET @nvarSql = 'UPDATE  [64.168.228.216].[eelife_v2].[dbo].[persons] SET '  + @nvarSql  + ' WHERE SSN = ' +  "'" + LTRIM(RTRIM(@cSSN1)) + "'"
								IF @intCurrentDatabase = 0
									SET @nvarSql = 'UPDATE [' + @varServerName + '].[' + @varDatabaseName + '].[dbo].[persons]' + char(13) + 'SET ' + @nvarSql + char(13)
								ELSE
									SET @nvarSql = 'UPDATE [dbo].[CampusPersons]' + char(13) + 'SET ' + @nvarSql + char(13)
								
								SET @nvarSql = @nvarSql + 'WHERE SSN = ' + "'" + LTRIM(RTRIM(@cSSN1)) + "'"

								PRINT @nvarSql

								-- set nocount off

								exec sp_executesql @nvarSql 

								IF @@ERROR <> 0 
									BEGIN
										-- PRINT @nvarSql
										
										ROLLBACK TRANSACTION Verify_Trans

										CLOSE  Verify_Cursor
										DEALLOCATE Verify_Cursor

										SET @intErrNo  = 4

										GOTO ERRHANDLER
									END

								PRINT 'UPDATED'
								
								SET @TypeOfTrans = 'U'

								PRINT 'AFTER UPDATION' + '------' + @TypeOfTrans

								-- set nocount on 
							END
					END 
 			END
 

		-- Update the changeflag fiels of persons(CLONE)
		-- PRINT 'BEFORE' + ' :- ' +@TypeOfTrans + ' :- ' + LTRIM(RTRIM(@cSSN1)) 
		IF  @TypeOfTrans != 'N'
			BEGIN
				PRINT 'AFTER' + ':-' +@TypeOfTrans + ':-' +  LTRIM(RTRIM(@cSSN1)) 

				SET @nvarSqlup = 'UPDATE dbo.persons' + char(10) + char(13)
				SET @nvarSqlup = @nvarSqlup + 'SET ChangeFlag = ' + "'" + @TypeOfTrans + "'" + char(10) + char(13)
				SET @nvarSqlup = @nvarSqlup + 'WHERE SSN = ' + "'" + LTRIM(RTRIM(@cSSN1)) + "'"

				PRINT @nvarSqlup

				exec sp_executesql @nvarSqlup

				IF @@ERROR <> 0 
					BEGIN
						-- PRINT @nvarSql

						ROLLBACK TRANSACTION Verify_Trans

						CLOSE  Verify_Cursor
						DEALLOCATE Verify_Cursor
						
						SET @intErrNo  = 5

						GOTO ERRHANDLER
					END
			END

		COMMIT TRANSACTION Verify_Trans

		FETCH NEXT FROM Verify_Cursor into  
			@intPersonsID, 
			@intEmployersLocationID, @inteeSalutationID, @vFirstName, @vMiddleName, @vLastName, 
			@inteeGenderID, @cSSN, @cTaxID, @sdtDateOfBirth, @inteeMaritalStatusID, @vTitle, @vAddress, 
			@vAddress2, @vcity, @cstate, @vzip, @cHomePhone, @cworkPhone, @ccellularPhone, @cfax, 
			@vemail, @inteeClassID, @inteePersonStatusID, @sHireDate, @sAdjustedHireDate, 
			@sTerminationDate, @sLastTerminationDate, @sRetirementDate, @sLeaveofAbsenceDate, 
			@sDeathDate, @sClassDate, @vUserName, @intLogonID, @fNbOfPayChecks, @vEmployerKey, 
			@intOrgField1ID, @intOrgField2ID, @intOrgField3ID, @intOrgField4ID, @intOrgField5ID, 
			@intOrgField6ID, @intOrgField7ID, @intOrgField8ID, @intOrgField9ID, @mSalary1Value, 
			@mSalary2Value, @mSalary3Value, @sOrgDate1, @sOrgDate2, @sOrgDate3, @sOrgDate4, 
			@sOrgDate5, @mupdateNum, @tCOBRAFlag, @rDataChangeDate, @intAuditLogonID,
			@inteMapEmployersID, @inteMapJobsID, @inteMapFileLoadLogID, 
	
			@intPersonsID1, 
			@intEmployersLocationID1, @inteeSalutationID1, @vFirstName1, @vMiddleName1, @vLastName1, 
			@inteeGenderID1, @cSSN1, @cTaxID1, @sdtDateOfBirth1, @inteeMaritalStatusID1, @vTitle1, 
			@vAddress1, @vAddress21, @vcity1, @cstate1, @vzip1,	@cHomePhone1, @cworkPhone1, 
			@ccellularPhone1, @cfax1, @vemail1, @inteeClassID1, @inteePersonStatusID1, @sHireDate1,             
			@sAdjustedHireDate1, @sTerminationDate1, @sLastTerminationDate1, @sRetirementDate1, 
			@sLeaveofAbsenceDate1, @sDeathDate1, @sClassDate1, @vUserName1, @intLogonID1, 
			@fNbOfPayChecks1, @vEmployerKey1, @intOrgField1ID1, @intOrgField2ID1, @intOrgField3ID1, 
			@intOrgField4ID1, @intOrgField5ID1, @intOrgField6ID1, @intOrgField7ID1, @intOrgField8ID1, 
			@intOrgField9ID1, @mSalary1Value1, @mSalary2Value1, @mSalary3Value1, @sOrgDate11, 
			@sOrgDate21, @sOrgDate31, @sOrgDate41, @sOrgDate51, @mupdateNum1, @tCOBRAFlag1,
			@rDataChangeDate1, @intAuditLogonID1, 
			@inteMapEmployersID1, @inteMapJobsID1, @inteMapFileLoadLogID1, @intCampusPersonsID1, @cChangeFlag1

	END 
	
CLOSE  Verify_Cursor
DEALLOCATE Verify_Cursor
    
RETURN @intErrNo


ERRHANDLER:

	SELECT @vcMsg =
		CASE @intErrNo
			WHEN 1 THEN 'Cannot add LinkedServer [' + @varServerName + '].[' + @varDatabaseName + '] for user [' + @varUserName + '] and Password [' + @varPassword + ']'

			WHEN 2 THEN 'LinkedServer name cannot be blanked.'

			WHEN 3 THEN 'Records could not be inserted into Persons(CAMPUS) table for PersonsID ' + CONVERT(varchar(30), @intPersonsID) + '.'

			WHEN 4 THEN 'Persons(CAMPUS) Records could not be updated for PersonsID ' + CONVERT(varchar(30), @intPersonsID1) + '.'

			WHEN 5 THEN 'Cannot update change flag for SSN ' + @cSSN1 + '.'
		END

	RAISERROR(@vcMsg,16,1)

	RETURN @intErrNo







GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

