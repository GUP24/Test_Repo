CREATE PROCEDURE stage.sp_JobLogic_Generic_Census_Load_CVS_Caremark	
	(
		@intEmployersID		as int, 
		@intJobsID    		as int, 
		@intLogLoadID  		as int, 
		@intTestMode  		as int, 
		@intAuditMode  		as int, 
		@intTrackChanges  	as int 
	)

AS

/******************************************************************
Purpose :	This Proc will perform standard Inbound Interface logic for Generic Census files to Campus
			From CVS/Caremark

Inputs  :   EmployersID
			JobID
			TestMode
			NextYearMode
			TrackChanges
			AuditMode
			mapFileLoadLogID
		
Returns :   None

Authors	:	Richard W Collins	TD #3421

History:	
			
Notes:		

Sample:

	DECLARE @intEmployersID 		int
	DECLARE @intJobsID				int
	DECLARE @intTestMode 			int
    DECLARE	@intNextYearMode  		int
	DECLARE @intTrackChanges    	int
	DECLARE @intAuditMode 			int
	DECLARE @intLogLoadID 			int
	

	SET 	@intEmployersID 	= 131
	SET 	@intJobsID 			= 1300
	SET 	@intTestMode 		= 1
	SET 	@intNextYearMode 	= 0
	SET 	@intTrackChanges 	= 1
	SET 	@intAuditMode 		= 1
	SET 	@intLogLoadID 		= -1

exec sp_JobLogic_Generic_Census_Load_CVS_Caremark	@intEmployersID, @intJobsID, @intTestMode, @intNextYearMode, 
													@intTrackChanges, @intAuditMode, @intLogLoadID
*******************************************************************/
DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE	@varAllowTerms			varchar(255)
DECLARE	@vcDefaultNHClassDateToHireDate	varchar(255)

DECLARE	@dteMaxDate				smalldatetime

DECLARE @varStoredProc			varchar(200)
DECLARE @varLogMsg				varchar(200)
/*
	DECLARE @intEmployersID 		int
	DECLARE @intJobsID				int
	DECLARE @intTestMode 			int
    DECLARE	@intNextYearMode  		int
	DECLARE @intTrackChanges    	int
	DECLARE @intAuditMode 			int
	DECLARE @intLogLoadID 			int
	
	SET 	@intEmployersID 	= 131
	SET 	@intJobsID 			= 1300
	SET 	@intTestMode 		= 1
	SET 	@intNextYearMode 	= 0
	SET 	@intTrackChanges 	= 1
	SET 	@intAuditMode 		= 1
	SET 	@intLogLoadID 		= -1
*/
SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_Generic_Census_Load_CVS_Caremark'


/*************************************************************************
	Generic CONVERSION Logic to BAFF Standard Layout
*************************************************************************/

/*************************************************************************
	Generic CONVERSION TO BAFFInEmployees
*************************************************************************/

SET @varLogMsg = 'Generic CONVERSION TO BAFFInEmployees'

INSERT INTO BAFFInEmployees
(
	mapEmployersID,
	mapJobsID,
	mapFileLoadLogID,
	RecordType,
	EmployersLocationName,
	SalutationID,
	FirstName,
	MiddleName,
	LastName,
	GenderID,
	SSN,
	DateOfBirth,
	MaritalStatusID,
	Title,
	Address,
	Address2,
	City,
	State,
	Zip,
	--ZipExt,
	HomePhone,
	--	WorkPhone,
	--	CellularPhone,
	--	Fax,
	--  Email,
	ClassID,
	PersonStatusID,
	PayCycleID,
	HireDate,
	AdjustedHireDate,
	TerminationDate,
	RetirementDate,
	LeaveofAbsenceDate,
	DeathDate,
	ClassDate,
	EmployerKey,
	--OrgField1ID,
	--OrgField2ID,
	--OrgField3ID,
	--OrgField4ID,
	--OrgField5ID,
	--OrgField6ID,
	--OrgField7ID,
	--OrgField8ID,
	--OrgField9ID,
	Salary1Value,
	--Salary2Value,
	--Salary3Value,
	--OrgDate1,
	--OrgDate2,
	--OrgDate3,
	--OrgDate4,
	--OrgDate5,
	--COBRAFlag,
	--County,
	Country,
	--HCEFlag,
	--TerminationReason,
	--HandicapStatus,
	--AddressChangeDate,
	--LeaveOfAbsenceReason,
	--LeaveOfAbsenceReturnDate,
	--MedicareABeginDate,
	--MedicareAEndDate,
	--MedicareBBeginDate,
	--MedicareBEndDate,
	--MedicareNumber,
	--MedicareReason,
	--InfoField1,
	--InfoField2,
	--InfoField3,
	--InfoField4,
	--InfoField5,
	--InfoField6,
	--InfoField7,
	--InfoField8,
	--IVRPin,
	LocationChangeDate,
	--LTDDate,
	--LTDReturnDate,
	OverrideEligibilityFlag,
	--OverrideZip,
	--OverrideState,
	--DataChangeDate,
	--InitialUserName,
	--InitialPassword,
	--NameSuffix,
	BirthState,
	--Department,
	--OccupationCode,
	HoursWorkedPerWeek,
	PayCheckFreq
	--Salary4Value,
	--Salary5Value,
	--Salary6Value,
	--Salary7Value,
	--EmployeeID,
	--ErrorFlag,
	--ActionFlag
)
SELECT
	@intEmployersID	,				--	mapEmployersID
	@intJobsID,						--	mapJobsID
	@intLogLoadID,					--	mapFileLoadLogID
	'EM',							-- 	RecordType
	C2.[State_Worked],				-- 	EmployersLocationName
	'0',							--	SalutationID
	C1.[FirstName],					--	FirstName
	C1.[MidInitial],				--	MiddleName
	C1.[LastName],					--	LastName
	C2.[Sex],						--	GenderID
	C1.[SSN],						--	SSN
	C1.[Emp_DOB],					--	DateOfBirth
	ISNULL(C1.[Sp_LastName],'')	as	MaritalStatusID,--	MaritalStatusID,
	'',								--	Title,
	C1.[Address1],					--	Address
	C1.[Address2],					--	Address2
	C1.[City],						--	City
	C1.[State],						-- 	State
	C1.[Zip],						--	Zip
	-- 	ZipExt
	CASE WHEN C2.[Phone] IS NOT NULL THEN LEFT(C2.[Phone],3) + '-' + SubString(C2.[Phone],4,3) + '-' + Right(C2.[Phone],4)
	ELSE NULL END,					--	HomePhone
	--	WorkPhone
	-- 	CellularPhone
	--	Fax
	--	Email
	CASE WHEN C1.[Full_Part] = 1 AND C1.[Pay_Freq] = 'M' THEN '2'
		 WHEN C1.[Full_Part] = 1 AND C1.[FLSA] = 'E' AND C1.[Pay_Freq] != 'M' THEN '1'
		 WHEN C1.[Full_Part] = 1 AND C1.[FLSA] = 'N' AND C1.[Pay_Freq] != 'M' THEN '5'
	ELSE '0' END,															--	ClassID
	C1.[Emp_Status],														--	PersonStatusID
	C1.[Pay_Freq],															--	PayCycleID
	CASE WHEN C1.[Full_Part] = 1 THEN C1.[Date_FT] ELSE convert(varchar,getdate(),101) END,		--	HireDate
	CASE WHEN C1.[Full_Part] = 1 THEN C1.[Date_FT] ELSE convert(varchar,getdate(),101) END,		--	AdjustedHireDate
	NULL,																	--	TerminationDate
	NULL,																	--	RetirementDate
	NULL,																	--	LeaveofAbsenceDate
	NULL,																	--	DeathDate
	CASE WHEN C1.[Full_Part] = 1 THEN C1.[Date_FT] ELSE convert(varchar,getdate(),101) END,		--	ClassDate
	C1.[Emplid],															--	EmployerKey
	--OrgField1ID
	--OrgField2ID
	--OrgField3ID,
	--OrgField4ID,
	--OrgField5ID,
	--OrgField6ID,
	--OrgField7ID,
	--OrgField8ID,
	--OrgField9ID,
	C1.[Ann_Earn],					--	Salary1Value
	--Salary2Value,
	--Salary3Value,
	--OrgDate1,
	--OrgDate2,
	--OrgDate3,
	--OrgDate4,
	--OrgDate5,
	--COBRAFlag,
	--County,
	'USA',							--	Country
	--HCEFlag,
	--TerminationReason,
	--HandicapStatus,
	--AddressChangeDate,
	--LeaveOfAbsenceReason,
	--LeaveOfAbsenceReturnDate,
	--MedicareABeginDate,
	--MedicareAEndDate,
	--MedicareBBeginDate,
	--MedicareBEndDate,
	--MedicareNumber,
	--MedicareReason,
	--InfoField1,
	--InfoField2,
	--InfoField3,
	--InfoField4,
	--InfoField5,
	--InfoField6,
	--InfoField7,
	--InfoField8,
	--IVRPin,
	CASE WHEN C1.[Full_Part] = 1 THEN C1.[Date_FT] ELSE convert(varchar,getdate(),101) END,	--LocationChangeDate,
	--LTDDate,
	--LTDReturnDate,
	'0',							--	OverrideEligibilityFlag
	--OverrideZip,
	--OverrideState,
	--DataChangeDate,
	--InitialUserName,
	--InitialPassword,
	--NameSuffix,
	'xx',							--	BirthState
	--Department,
	--OccupationCode,
	'0.00',							--	HoursWorkedPerWeek
	'0'								--	PayCheckFreq
	--Salary4Value,
	--Salary5Value,
	--Salary6Value,
	--Salary7Value,
	--EmployeeID,
	--ErrorFlag,
	--ActionFlag
FROM	DataInCVSCaremarkLife C1
			LEFT JOIN DataInCVSCaremarkSTDLTD C2
				ON	C1.[mapJobsID] 	= 	C2.[mapJobsID]
				AND C1.[SSN]		=	C2.[Empl_SSN]
WHERE	C1.[mapJobsID] = @intJobsID
	
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		




/*************************************************************************
	CUSTOM CONVERSIONS BAFFInEmployees
*************************************************************************/
SET @varLogMsg = 'CUSTOM CONVERSIONS -- BAFFInEmployees'

UPDATE	DI
SET		EmployersLocationName	=	CASE 
									WHEN EmployersLocationName = 'NY' THEN '3'
									WHEN EmployersLocationName = 'HI' THEN '4'
									ELSE '1'
									END,
		MaritalStatusID 	= 	CASE 
									WHEN LTRIM(RTRIM(MaritalStatusID)) = '' THEN '1' 
								ELSE '2' END,
								
		GenderID			=	CASE 
									WHEN GenderID = 'M' THEN '1'
									WHEN GenderID = 'F' THEN '2'
								ELSE '0' END,

		SSN					=	LEFT(SSN,3) + '-' + Substring(SSN,4,2) + '-' + RIGHT(SSN,4),
		ClassDate			=	CASE WHEN ClassDate = '00/00/0000' THEN HireDate ELSE ClassDate END,
		AdjustedHireDate	=	CASE WHEN AdjustedHireDate = '00/00/0000' THEN HireDate ELSE AdjustedHireDate END,
		PayCycleID			=	CASE 	
									WHEN PayCycleID = 'B' THEN '60' 
									WHEN PayCycleID = 'M' THEN '30' 
								--	WHEN PayCycleID = 'S' THEN '50' 
									WHEN PayCycleID = 'W' THEN '70' 
								ELSE NULL END,
		PersonStatusID		=	CASE 	
									WHEN PersonStatusID = 'A' THEN '14' 
									WHEN PersonStatusID in ('L','P','S') THEN '4'
									WHEN PersonStatusID = 'T' THEN '1'
								ELSE NULL END						
FROM	BAFFInEmployees DI		
WHERE	DI.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

SET @varLogMsg = 'CUSTOM CONVERSIONS -- BAFFInEmployees - replace invalid phone #000-000-0000 with NULL'

UPDATE	DI
SET		HomePhone	=	NULL
FROM	BAFFInEmployees DI		
WHERE	DI.[mapJobsID] = @intJobsID
AND		DI.[HomePhone] = '000-000-0000'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	
	
SET @varLogMsg = 'CUSTOM CONVERSIONS -- BAFFInEmployees - replace invalid phone #. with NULL'

UPDATE	DI
SET		HomePhone	=	NULL
FROM	BAFFInEmployees DI		
WHERE	DI.[mapJobsID] = @intJobsID
AND		DI.[HomePhone] LIKE '%.%'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	

SET @varLogMsg = 'CUSTOM CONVERSIONS -- BAFFInEmployees - replace invalid phone #cel with NULL'

UPDATE	DI
SET		HomePhone	=	NULL
FROM	BAFFInEmployees DI		
WHERE	DI.[mapJobsID] = @intJobsID
AND		DI.[HomePhone] LIKE '%cel%'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
			

SET @varLogMsg = 'CUSTOM CONVERSIONS -- BAFFInEmployees - replace invalid phone length with NULL'

UPDATE	DI
SET		HomePhone	=	NULL
FROM	BAFFInEmployees DI		
WHERE	DI.[mapJobsID] = @intJobsID
AND		Len(DI.[HomePhone]) in (8,11)
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

SET @varLogMsg = 'CUSTOM CONVERSIONS -- BAFFInEmployees - replace invalid phone x with NULL'

UPDATE	DI
SET		HomePhone	=	NULL
FROM	BAFFInEmployees DI		
WHERE	DI.[mapJobsID] = @intJobsID
AND		DI.[HomePhone] LIKE '%x%'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

SET @varLogMsg = 'CUSTOM CONVERSIONS -- BAFFInEmployees - replace invalid phone ijo with NULL'

UPDATE	DI
SET		HomePhone	=	NULL
FROM	BAFFInEmployees DI		
WHERE	DI.[mapJobsID] = @intJobsID
AND		DI.[HomePhone] LIKE '%ijo%'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


/*************************************************************************
	Remove Invalid Records from BAFFInEmployees 
*************************************************************************/
SET @varLogMsg = 'Move Invalid Records from BAFFInEmployees to DataInBAFFEmployees - HireDate = 00/00/0000'

DELETE FROM DataInBAFFEmployees
WHERE mapJobsID = @intJobsID

INSERT INTO DataInBAFFEmployees

SELECT *
FROM 	BAFFInEmployees 
WHERE 	[mapJobsID] = @intJobsID
AND		HireDate = '00/00/0000'

DELETE
FROM	BAFFInEmployees
WHERE 	[mapJobsID] = @intJobsID
AND		HireDate = '00/00/0000'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	
	

-- Remove Terms / LOA
SET @varLogMsg = 'Move Invalid Records from BAFFInEmployees to DataInBAFFEmployees - Terms / LOA'
INSERT INTO DataInBAFFEmployees

SELECT *
FROM 	BAFFInEmployees 
WHERE 	[mapJobsID] = @intJobsID
AND		PersonStatusID != 14

DELETE
FROM	BAFFInEmployees
WHERE 	[mapJobsID] = @intJobsID
AND		PersonStatusID != 14
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	

-- Remove ClassID = 0 (not Full Time, Exempt or Non-Exempt)
SET @varLogMsg = 'Move Invalid Records from BAFFInEmployees to DataInBAFFEmployees - ClassID = 0 (not Full Time, Exempt or Non-Exempt)'
INSERT INTO DataInBAFFEmployees

SELECT *
FROM 	BAFFInEmployees 
WHERE 	[mapJobsID] = @intJobsID
AND		ClassID = '0'

DELETE
FROM	BAFFInEmployees
WHERE 	[mapJobsID] = @intJobsID
AND		ClassID = '0'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	
				
/*************************************************************************
	Archive BAFFInEmployees Table
*************************************************************************/
SET @varLogMsg = 'Archive BAFFInEmployees table'

DELETE FROM ArchiveBAFFInEmployees


INSERT INTO ArchiveBAFFInEmployees

SELECT *
FROM 	BAFFInEmployees 
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	
		
		
	
/*************************************************************************
	Generic CONVERSION TO BAFFInDependents
*************************************************************************/

SET @varLogMsg = 'Generic CONVERSION TO BAFFInDependents'

INSERT INTO BAFFInDependents
(
	mapEmployersID,
	mapJobsID,
	mapFileLoadLogID,
	RecordType,
	EmployeeSSN,
	DependentsID,
	DependentOrder,
	IsBeneficiary,
	FirstName,
	MiddleName,
	LastName,
	Gender,
	SSN,
	DateOfBirth,
	MaritalStatusID,
	Title,
	--Email,
	SameAddressAsPerson,
	--Address,
	--Address2,
	--City,
	--State,
	--Zip,
	--ZipExt,
	--HomePhone,
	--WorkPhone,
	DependentRelationID,
	DependentStatusID,
	--EmployerKey,
	--COBRAFlag,
	--County,
	--Country,
	--MedicareABeginDate,
	--MedicareAEndDate,
	--MedicareBBeginDate,
	--MedicareBEndDate,
	--MedicareNumber,
	--MedicareReason,
	--SchoolName,
	--DataChangeDate,
	--NameSuffix,
	SalutationID
	--EmployeeGUID,
	--DependentGUID,
	--DeathDate,
	--ErrorFlag,
	--ActionFlag,
	--VerificationFlag,
	--VerificationChangeDate,
	--ExternalKey
)
SELECT
	@intEmployersID,			--	mapEmployersID
	@intJobsID,					--	mapJobsID
	@intLogLoadID,				--	mapFileLoadLogID
	'DE',						--	RecordType
	C1.[SSN],					--	EmployeeSSN
	REPLACE(C1.[Sp_SSN],'-',''),				--	DependentsID
	'2',						--	DependentOrder
	'3',						--	IsBeneficiary,
	C1.[Sp_FirstName],			--	FirstName
	C1.[Sp_MidInitial],			--	MiddleName
	C1.[Sp_LastName],			--	LastName
	'0',						--	Gender
	C1.[Sp_SSN],				--	SSN
	C1.[Sup_Sp_DOB],			--	DateOfBirth
	'2',						--	MaritalStatusID
	'',							--	Title
	--	Email
	'1',						--	SameAddressAsPerson
	--Address,
	--Address2,
	--City,
	--State,
	--Zip,
	--ZipExt,
	--HomePhone,
	--WorkPhone,
	'2',						--	DependentRelationID
	'1',						--	DependentStatusID
	
	
	--EmployerKey,
	--COBRAFlag,
	--County,
	--Country,
	--MedicareABeginDate,
	--MedicareAEndDate,
	--MedicareBBeginDate,
	--MedicareBEndDate,
	--MedicareNumber,
	--MedicareReason,
	--SchoolName,
	--DataChangeDate,
	--NameSuffix,
	'0'						--SalutationID,
	--EmployeeGUID,
	--DependentGUID,
	--DeathDate,
	--ErrorFlag,
	--ActionFlag,
	--VerificationFlag,
	--VerificationChangeDate,
	--ExternalKey
	
FROM	
	DataInCVSCaremarkLife C1
WHERE	C1.[mapJobsID] = @intJobsID
AND		LEFT(C1.[Sp_SSN],3)	!=	'000'
	
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

/*************************************************************************
	CUSTOM CONVERSIONS BAFFInDependents
*************************************************************************/	
SET @varLogMsg = 'CUSTOM CONVERSIONS -- BAFFInDependents'

UPDATE	DI
SET		EmployeeSSN		= 	LEFT(EmployeeSSN,3) + '-' + Substring(EmployeeSSN,4,2) + '-' + RIGHT(EmployeeSSN,4),
		SSN				=	LEFT(SSN,3) + '-' + Substring(SSN,4,2) + '-' + RIGHT(SSN,4),
		DateOfBirth		=	CASE WHEN DateOfBirth = '00/00/0000' THEN '' ELSE DateOfBirth END
FROM	BAFFInDependents DI
WHERE	DI.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
		
		
/*************************************************************************
	Archive BAFFInEmployees Table
*************************************************************************/
SET @varLogMsg = 'Archive BAFFInDependents table'

DELETE FROM ArchiveBAFFInDependents


INSERT INTO ArchiveBAFFInDependents

SELECT *
FROM 	BAFFInDependents 
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	

SET @varLogMsg = 'Delete Orphaned DE records'	

DELETE DE
FROM BAFFInDependents DE
	INNER JOIN DataInBAFFEmployees BI
		ON DE.EmployeeSSN = BI.SSN
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		 



		
/*************************************************************************
		Generic CONVERSION TO BAFFInEmployeeCoverage
*************************************************************************/

SET @varLogMsg = 'CUSTOM CONVERSIONS -- BAFFInEmployeeCoverage - Product 14'
		
EXEC sp_br_Generic_Insert_BAFF_Coverage_CVS_Caremark @intEmployersID,@intJobsID,@intLogLoadID,'14'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


SET @varLogMsg = 'CUSTOM CONVERSIONS -- BAFFInEmployeeCoverage - Product 8'
		
EXEC sp_br_Generic_Insert_BAFF_Coverage_CVS_Caremark @intEmployersID,@intJobsID,@intLogLoadID,'8'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		



SET @varLogMsg = 'CUSTOM CONVERSIONS -- BAFFInEmployeeCoverage - Product 16'
		
EXEC sp_br_Generic_Insert_BAFF_Coverage_CVS_Caremark @intEmployersID,@intJobsID,@intLogLoadID,'16'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


SET @varLogMsg = 'CUSTOM CONVERSIONS -- BAFFInEmployeeCoverage - Product 18'
		
EXEC sp_br_Generic_Insert_BAFF_Coverage_CVS_Caremark @intEmployersID,@intJobsID,@intLogLoadID,'18'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


SET @varLogMsg = 'CUSTOM CONVERSIONS -- BAFFInEmployeeCoverage - Product 5'
		
EXEC sp_br_Generic_Insert_BAFF_Coverage_CVS_Caremark @intEmployersID,@intJobsID,@intLogLoadID,'5'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

SET @varLogMsg = 'CUSTOM CONVERSIONS -- BAFFInEmployeeCoverage - Product 52'
		
EXEC sp_br_Generic_Insert_BAFF_Coverage_CVS_Caremark @intEmployersID,@intJobsID,@intLogLoadID,'52'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

SET @varLogMsg = 'CUSTOM CONVERSIONS -- BAFFInEmployeeCoverage - Product 70'
		
EXEC sp_br_Generic_Insert_BAFF_Coverage_CVS_Caremark @intEmployersID,@intJobsID,@intLogLoadID,'70'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


SET @varLogMsg = 'CUSTOM CONVERSIONS -- BAFFInEmployeeCoverage - Product 6'
		
EXEC sp_br_Generic_Insert_BAFF_Coverage_CVS_Caremark @intEmployersID,@intJobsID,@intLogLoadID,'6'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


SET @varLogMsg = 'CUSTOM CONVERSIONS -- BAFFInEmployeeCoverage - Product 7'
		
EXEC sp_br_Generic_Insert_BAFF_Coverage_CVS_Caremark @intEmployersID,@intJobsID,@intLogLoadID,'7'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


SET @varLogMsg = 'CUSTOM CONVERSIONS -- BAFFInEmployeeCoverage - Product 13'
		
EXEC sp_br_Generic_Insert_BAFF_Coverage_CVS_Caremark @intEmployersID,@intJobsID,@intLogLoadID,'13'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		




		
/*************************************************************************
	Archive BAFFInEmployeeCoverage Table
*************************************************************************/
SET @varLogMsg = 'Archive BAFFInDependents table'

DELETE FROM ArchiveBAFFInEmployeeCoverage


INSERT INTO ArchiveBAFFInEmployeeCoverage

SELECT *
FROM 	BAFFInEmployeeCoverage 
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	
		

SET @varLogMsg = 'Delete Orphaned EC records'	

DELETE EC
FROM BAFFInEmployeeCoverage EC
	INNER JOIN DataInBAFFEmployees BI
		ON EC.SSN = BI.SSN
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		 


		
/*************************************************************************
		TESTING LINE!!!! REMOVE WHEN DONE TESTING BAFF MAPPING
*************************************************************************/

--	GOTO EXIT_PROCEDURE






/*************************************************************************
CONVERSION
*************************************************************************/
SET @varLogMsg = 'Conversions'

EXEC sp_conversion_BAFF					@intEmployersID, @intJobsID, @intLogLoadID


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 1
		GOTO 	ERRORHANDLER
	END
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg



/*************************************************************************
2/25/2003 -CCR - Paramatarized the Exclusion of Terms
*************************************************************************/
EXEC	sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'AllowTermsToBeLoaded',  	@varAllowTerms OUTPUT

SET @varLogMsg = 'Allow Terms to be Loaded = ' + ISNULL(@varAllowTerms, '0')

IF		(@varAllowTerms IS NULL OR @varAllowTerms = '0')
		EXEC	sp_ec_TermStatusOnCensus	@intEmployersID, @intJobsID
		


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 1
		GOTO 	ERRORHANDLER
	END
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg		

/*************************************************************************
	TD #2506 Set Dependent Order
*************************************************************************/
SET @varLogMsg = 'Set Dependent Order'

EXEC	sp_br_CensusLoad_UpdateDepOrder	@intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg		
	
	
-- Clean out the table first
--	TRUNCATE TABLE DataOrphanRecord
DELETE
FROM	DataOrphanRecord
WHERE	[mapJobsID] = @intJobsID

/*************************************************************************
EDIT CHECKS
*************************************************************************/
SET @varLogMsg = 'Edit Check BAFF'

EXEC sp_EditCheck_BAFF						@intEmployersID, @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 1
		GOTO 	ERRORHANDLER
	END
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
BUSINESS RULES
*************************************************************************/
SET @varLogMsg = 'Business Rule Edit checks'

SET @dteMaxDate = GETDATE()

EXEC sp_ec_CoverageLevelCheck				@intEmployersID, @intJobsID, 'BAFFInEmployeeCoverage', 'BAFFInDependents', 'BAFFInDependentCoverage', 'CoverageLevelsID', 'DependentRelationID', @dteMaxDate
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'sp_ec_CoverageLevelCheck', 1, -1, @@ERROR

EXEC sp_ec_ValidCoverageLevelCheck			@intEmployersID, @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'sp_ec_ValidCoverageLevelCheck', 1, -1, @@ERROR

EXEC sp_ec_ZeroCoverageLevelCheck			@intEmployersID, @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'sp_ec_ZeroCoverageLevelCheck', 1, -1, @@ERROR




EXEC sp_ec_DC_no_DP							@intEmployersID, @intJobsID, 'BAFFInDependents', 		'BAFFInDependentCoverage', 'DependentsID'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'sp_ec_DC_no_DP', 1, -1, @@ERROR

EXEC sp_ec_DC_no_EC							@intEmployersID, @intJobsID, 'BAFFInEmployeeCoverage', 	'ProductsID', 				'OptionsID', 	'SSN', 			'BAFFInDependents', 'BAFFInDependentCoverage', 'DependentsID', 'ProductsID', 'OptionsID', 'EmployeeSSN'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'sp_ec_DC_no_EC', 1, -1, @@ERROR

EXEC sp_ec_DP_no_EM							@intEmployersID, @intJobsID, 'BAFFInEmployees', 		'BAFFInDependents', 		'SSN', 			'EmployeeSSN'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'sp_ec_DP_no_EM', 1, -1, @@ERROR

EXEC sp_ec_EC_no_EM							@intEmployersID, @intJobsID, 'BAFFInEmployees', 		'BAFFInEmployeeCoverage', 	'SSN'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'sp_ec_DP_no_EM', 1, -1, @@ERROR

EXEC sp_br_TaxFlag 							@intEmployersID, @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'sp_br_TaxFlag', 1, -1, @@ERROR





IF @@ERROR != 0 
	BEGIN
		SET		@intError = 1
		GOTO 	ERRORHANDLER
	END
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg






/*************************************************************************
	Persons
*************************************************************************/
SET @varLogMsg = 'sp_populate_Persons'

EXEC sp_populate_Persons 					@intEmployersID, @intJobsID
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		



/*************************************************************************
	PersonCoverage
*************************************************************************/
SET @varLogMsg = 'sp_populate_PersonCoverage'

EXEC sp_populate_PersonCoverage				@intEmployersID, @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

/*************************************************************************
	Dependents
*************************************************************************/
SET @varLogMsg = 'sp_populate_Dependents'

EXEC sp_populate_Dependents 				@intEmployersID, @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


/*************************************************************************
	Call customized code for inbound job
*************************************************************************/
SET @varLogMsg = 'sp_update_MapperData'

EXEC sp_update_MapperData					@intEmployersID, @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


/*************************************************************************
	Set Volume, MonthlyPremium, Rate and RatePer for Basic Life and Basic AD&D
*************************************************************************/
SET @varLogMsg = 'Set Volume, MonthlyPremium, Rate and RatePer for Basic Life'

UPDATE	APC
SET		Volume = ceiling(convert(decimal(18,4), Round(Salary1Value + ((0.0100/100) * 49), -log10(0.01000)))/1000.00000) * 1000.00000,
		RatePer = 1000.00,
		Rate = 1.0000,
		MonthlyPremium = ceiling(convert(decimal(18,4), Round(Salary1Value + ((0.0100/100) * 49), -log10(0.01000)))/1000.00000)
FROM	AppPersonCoverage50 APC
		INNER JOIN PersonSalaryValue50 PSV
			ON PSV.PersonsID = APC.PersonsID
WHERE	APC.mapJobsID = @intJobsID
AND		APC.ProductsID = 2513
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


SET @varLogMsg = 'Set Volume, MonthlyPremium, Rate and RatePer for Basic AD&D'

UPDATE	APC
SET		Volume = ceiling(convert(decimal(18,4), Round(Salary1Value + ((0.0100/100) * 49), -log10(0.01000)))/1000.00000) * 1000.00000,
		RatePer = 1000.00,
		Rate = 1.0000,
		MonthlyPremium = ceiling(convert(decimal(18,4), Round(Salary1Value + ((0.0100/100) * 49), -log10(0.01000)))/1000.00000)
FROM	AppPersonCoverage50 APC
		INNER JOIN PersonSalaryValue50 PSV
			ON PSV.PersonsID = APC.PersonsID
WHERE	APC.mapJobsID = @intJobsID
AND		APC.ProductsID = 2514
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		



SET @varLogMsg = 'Set Volume, MonthlyPremium for Max Volume of 1 million for Basic Life & AD&D'

UPDATE	APC
SET		Volume = 1000000,
		RatePer = 1000.00,
		Rate = 1.0000,
		MonthlyPremium = 1000.00
FROM	AppPersonCoverage50 APC
		INNER JOIN PersonSalaryValue50 PSV
			ON PSV.PersonsID = APC.PersonsID
WHERE	APC.mapJobsID = @intJobsID
AND		APC.ProductsID in (2513, 2514)
AND		APC.Volume > 1000000
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		




EXIT_PROCEDURE:

RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error at ' + @varLogMsg
			ELSE 'General Error at #' + Cast(@intError as varchar)
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	
	/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'Error', @varMessage, 0, 0
	
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
