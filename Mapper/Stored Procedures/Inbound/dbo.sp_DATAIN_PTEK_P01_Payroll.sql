SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_DATAIN_PTEK_P01_Payroll    Script Date: 4/5/2002 10:25:32 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_DATAIN_PTEK_P01_Payroll]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_DATAIN_PTEK_P01_Payroll]
GO


CREATE PROCEDURE [dbo].[sp_DATAIN_PTEK_P01_Payroll](	@intEmployersID 	as int,
												@intJobsID 			as int,
												@intLogLoadID		as int)
AS

SET NOCOUNT ON

DECLARE @varSql	varchar(8000)

--Purge the data for the load
DELETE 	
FROM	BAFFInEmployees
WHERE	mapEmployersID = @intEmployersID
AND		mapJobsID = @intJobsID

/************************************************************
--Insert new Employee Data for BAFFInEmployees
************************************************************/
INSERT INTO BAFFInEmployees(
	[mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	[RecordType],
	[EmployersLocationName],
	[SalutationID],
	[FirstName],
	[MiddleName],
	[LastName],
	[GenderID],
	[SSN],
	[DateOfBirth],
	[MaritalStatusID],
	[Title],
	[Address],
	[Address2],
	[City],
	[State],
	[Zip],
	[ZipExt],
	[HomePhone],
	[WorkPhone],
	[CellularPhone],
	[Fax],
	[Email],
	[ClassID],
	[PersonStatusID],
	[PayCycleID],
	[HireDate],
	[AdjustedHireDate],
	[TerminationDate],
	[RetirementDate],
	[LeaveofAbsenceDate],
	[DeathDate],
	[ClassDate],
	[EmployerKey],
	[OrgField1ID],
	[OrgField2ID],
	[OrgField3ID],
	[OrgField4ID],
	[OrgField5ID],
	[OrgField6ID],
	[OrgField7ID],
	[OrgField8ID],
	[OrgField9ID],
	[Salary1Value],
	[Salary2Value],
	[Salary3Value],
	[Salary4Value],
	[Salary5Value],
	[OrgDate1],
	[OrgDate2],
	[OrgDate3],
	[OrgDate4],
	[OrgDate5],
	[COBRAFlag],
	[LeaveOfAbsenceReturnDate],
	[ErrorFlag]
	)
	(SELECT @intEmployersID,
		@intJobsID,
		@intLogLoadID,
		'EE' AS RecordType,
		[COMPANYCODE] AS EmployersLocationName,
		0 AS SalutationID,
		[FIRSTNAME] AS FirstName,
		/*
		FirstName = 
			CASE 
				WHEN patindex('% %', FIRSTNAME) > 0 THEN LEFT(FIRSTNAME, patindex('% %', FIRSTNAME) - 1)
				ELSE FIRSTNAME
			END,
		*/
		Null AS MiddleName,
		[LASTNAME] AS LastName,
		[GENDER] AS GenderID,
		[SOCIALSECURITY#] AS SSN,
		[BIRTHDATE] AS DateOfBirth,
		-- MaritalStatusID = ISNULL([ACTMARITALSTATUS], '0'),
		MaritalStatusID =
			CASE LEN(LTRIM(RTRIM(ISNULL([ACTMARITALSTATUS], ''))))
				WHEN 0 THEN '0'
				ELSE [ACTMARITALSTATUS]
			END,
		Null AS Title,
		[STREETLINE1] AS Address,
		[STREETLINE2] AS Address2,
		[CITY] AS City,
		[STATE] AS State,
		Zip = CASE LEN(LTRIM(RTRIM([ZIPCODE])))
			WHEN 0 THEN Null
			ELSE LEFT([ZIPCODE], 5)
		END,
		ZipExt = CASE LEN(LTRIM(RTRIM([ZIPCODE])))
			WHEN 5 THEN Null
			ELSE RIGHT([ZIPCODE], 4)
		END,
		Null AS HomePhone,
		[BUSAREACODEPHONE#] + [BUSPHONEEXTENSION] AS WorkPhone,
		Null AS CellularPhone,
		Null AS Fax,
		[EMAILADDRESS] AS Email,
		[EMPLOYEETYPE] AS ClassID,
		[STATUS] AS PersonStatusID,
		1 AS PayCycleID,
		-- ISNULL([REHIREDATE], [HIREDATE]) AS HireDate,
		HireDate =
			CASE LEN(LTRIM(RTRIM(ISNULL([REHIREDATE], ''))))
				WHEN 10 THEN [REHIREDATE]
				ELSE [HIREDATE]
			END,
		Null AS AdjustedHireDate,
		[TERMINATIONDATE] AS TerminationDate,
		Null AS RetirementDate,
		-- [LEAVEOFABSENCESTARTDATE] AS LeaveofAbsenceDate,
		LeaveofAbsenceDate =
			CASE LEN(LTRIM(RTRIM(ISNULL([LEAVEOFABSENCESTARTDATE], ''))))
				WHEN 10 THEN [LEAVEOFABSENCESTARTDATE]
				ELSE Null
			END,
		Null AS DeathDate,
		[EMPLOYEETYPECHANGEDATE] AS ClassDate,
		[FILE#] AS EmployerKey,
		[HOMEDEPARTMENT] AS OrgField1ID,
		[JOBTITLEDESCR] AS OrgField2ID,
		[EMPLOYEETYPE] AS OrgField3ID,
		Null AS OrgField4ID,
		[STATUS] AS OrgField5ID,
		[WORKEDST] AS OrgField6ID,
		Null AS OrgField7ID,
		Null AS OrgField8ID,
		Null AS OrgField9ID,
		Salary1Value = 
			CASE RATETYPE
				WHEN 'H' THEN CAST([RATE1AMT] AS VARCHAR)
				ELSE '0'
			END,
		CAST([ANNUALSALARY] AS VARCHAR) AS Salary2Value,
		Salary3Value = 
			CASE RATETYPE
				WHEN 'S' THEN CAST([RATE1AMT] AS VARCHAR)
				ELSE '0'
			END,
		CAST([ANNUALSALARY] AS VARCHAR) as Salary4Value,
		CAST([ANNUALSALARY] AS VARCHAR) AS Salary5Value,
		Null AS OrgDate1,
		Null AS OrgDate2,
		[REHIREDATE] AS OrgDate3,
		Null AS OrgDate4,
		Null AS OrgDate5,
		Null AS COBRAFlag,
		-- [LEAVEOFABSENCEENDDATE] AS LeaveOfAbsenceReturnDate,
		LeaveOfAbsenceReturnDate =
			CASE LEN(LTRIM(RTRIM(ISNULL([LEAVEOFABSENCEENDDATE], ''))))
				WHEN 10 THEN [LEAVEOFABSENCEENDDATE]
				ELSE Null
			END,
		Null AS ErrorFlag
FROM	[DataInPtekP01Payroll])
		
SET NOCOUNT ON  
  
DECLARE @iFieldCount   int  
DECLARE @vcSelect     varchar(1000)  
DECLARE @varDefault     varchar(10)  

  
SET @iFieldCount = 1  
  
WHILE @iFieldCount < 7 
 BEGIN  

 If @iFieldCount = 1
   SET @varDefault = ''   -- Dept ID - NULL

 If @iFieldCount = 2
   SET @varDefault = '' -- Job code - NULL

 If @iFieldCount = 3
   SET @varDefault = '' -- employee class - NULL

 If @iFieldCount = 4
   SET @varDefault = 'BWE' -- Pay group - BWE 

 If @iFieldCount = 5
   SET @varDefault = 'A' -- Employee status - A 
 
 If @iFieldCount = 6
   SET @varDefault = 'XX' -- WorkState - Unknown 
   
   

  SET @vcSelect =   
   '  
   UPDATE  tn  
   SET  [OrgField' + CAST(@iFieldCount AS varchar(1)) + 'ID]  =  ''' + @varDefault + '''
   FROM [BaffInEmployees] AS tn  
   INNER JOIN [camEmployers] e ON tn.mapEmployersID = e.[EmployersID]
   WHERE  tn.[mapJobsID]  =  ' + Cast(@intJobsID as varchar) + ' 
   AND  tn.[OrgField' + CAST(@iFieldCount AS char(1)) + 'ID] IS NULL  
   AND  e.[OrgField' + CAST(@iFieldCount AS char(1)) + 'Label] IS NOT NULL 
   '  
  
  
  -- PRINT @vcSelect  
  EXEC(@vcSelect)  
  
     
  SET @iFieldCount = @iFieldCount + 1  
 END 
 
 
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

