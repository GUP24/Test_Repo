CREATE PROCEDURE stage.sp_JobLogic_Generic_Demo_Load_CVS_Caremark	
	(
			@intEmployersID  as int, 
        	@intJobsID    as int, 
        	@intLogLoadID  as int, 
        	@intTestMode  as int, 
        	@intAuditMode  as int, 
        	@intTrackChanges  as int 
	)

AS

/******************************************************************
Purpose :	This Proc will perform the Inbound Interface
			logic for Generic formatted IBM Demo files to Campus for CVS/Caremark

Inputs  :   EmployersID
			JobID
			TestMode
			NextYearMode
			TrackChanges
			AuditMode
			mapFileLoadLogID
		
Returns :   None

Authors	:	Richard W Collins		04/08/2009

History:	Richard W Collins		04/24/2009	TD #3467 (BAEDI) and ITG #102768
			Added logic to map InfoField2 and EmployersLocation based on Home state
			instead of work state if C2 record is not present
			
			Added further mapping for InfoFields 3-6 for TCS Mapping
			
			Richard W Collins		04/24/2009	TD #3467 (BAEDI) Part 2 
			Added new fields to accomodate layout change from IBM and mapped to BAFF
			
			Richard W Collins		06/23/2009	TD #3512 (BAEDI)
			Added logic to omit loading records with a union identifier which is not blank or 876
			
			Richard W Collins		06/30/2009	TD #3519 (BAEDI)
			Fixed issue with Adjusted Hire Date using File run date
			
			Richard W Collins		07/14/2009	TD #3528 (BAEDI)
			Added logic for BAFF Class 9
			
			Richard W Collins		11/03/2009	TD #3657 (BAEDI)
			New logic for Caremark Mapping with CVS
			New OrgField Mapping
			New Logic on optional Caremark EE Load using new registry key
			CVSCaremarkH01_ErrorCaremark_EE = 1  -- Error Caremark EE
			CVSCaremarkH01_ErrorCaremark_EE = 0  -- Do not Error Caremark EE
								
			Richard W Collins		11/25/2009	TD #3688 (BAEDI)
			Fixed bug with LocationChangeDate
			
			Gopala					12/07/2009	TD #3688 (BAEDI)
			Removed logic to update HireDate, AdjHireDate etc...when applying classID logic.
			Use Campus HireDate and AdjHireDate if person already in Campus
			
			Gopala					12/09/2009	TD #3697 (BAEDI)
			Updated logic to always use C1.[State_Worked] for EmployersLocationName and OrgField1ID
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
	SET 	@intJobsID 			= 1305
	SET 	@intTestMode 		= 1
	SET 	@intNextYearMode 	= 0
	SET 	@intTrackChanges 	= 1
	SET 	@intAuditMode 		= 1
	SET 	@intLogLoadID 		= -1

exec sp_JobLogic_Generic_Demo_Load_CVS_Caremark	@intEmployersID, @intJobsID, @intTestMode, @intNextYearMode, 
											@intTrackChanges, @intAuditMode, @intLogLoadID
*******************************************************************/
DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)


DECLARE	@vcDefaultNHClassDateToHireDate	varchar(255)
DECLARE	@DefaultClassDateToHireDateWhenGreater		varchar(255)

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
	SET 	@intJobsID 			= 1305
	SET 	@intTestMode 		= 1
	SET 	@intNextYearMode 	= 0
	SET 	@intTrackChanges 	= 1
	SET 	@intAuditMode 		= 1
	SET 	@intLogLoadID 		= -1
*/
SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_Generic_Demo_Load_CVS_Caremark'


/*************************************************************************
	Generic CONVERSION Logic to BAFF Standard Layout
*************************************************************************/

/*************************************************************************
	Generic CONVERSION TO BAFFInEmployees
	-- Modified per TD #3657
	InfoField2 ---> OrgField1
	InfoField4 ---> OrgField2
	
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
	OrgField1ID,
	OrgField2ID,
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
	InfoField1,
	InfoField2,
	InfoField3,
	InfoField4,
	InfoField5,
	InfoField6,
	InfoField7,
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
--QC #3697
	C1.[State_Worked],				-- 	EmployersLocationName
--	CASE WHEN ISNULL(C1.[State_Worked],'') = '' THEN C1.[State_Worked] ELSE C2.[State_Worked] END, -- 	EmployersLocationName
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
/*	CASE WHEN C1.[Full_Part] = 1 AND C1.[Pay_Freq] = 'M' THEN '2'
		 WHEN C1.[Pay_Freq] IN ('B','W') AND (C1.[FLSA] = 'E' AND C1.[Full_Part] = 1) THEN '1'
		 WHEN C1.[CA_Exempt_Identifier] = 'LTDS' THEN '1'
		 WHEN C1.[Pay_Freq] IN ('B','W') AND (C1.[FLSA] = 'N' AND C1.[Full_Part] = 1) AND C1.[CA_Exempt_Identifier] IS NULL THEN '5'
		 WHEN C1.[Full_Part] = 2 AND C1.[State_Worked] IN ('NY','HI') THEN '7'
	ELSE '0' END, */
	'0',														--	ClassID
	C1.[Emp_Status],														--	PersonStatusID
	C1.[Pay_Freq],														--	PayCycleID
	--C1.[Hire_Date],														-- HireDate
	CASE WHEN C1.[Full_Part] = 1 THEN C1.[Date_FT] 
		 WHEN C1.[Full_Part] = 2 AND C1.[State_Worked] IN ('NY','HI') THEN C1.[Hire_Date] END,		--	HireDate
		 
	-- TD #3519
	CASE WHEN C1.[Full_Part] = 1 THEN C1.[Date_FT] 
		 WHEN C1.[Full_Part] = 2 AND C1.[State_Worked] IN ('NY','HI') THEN C1.[Hire_Date] END,		--	AdjustedHireDate
		 
	CASE WHEN C1.[Emp_Status] = 'T' THEN C1.[Term_Date] ELSE NULL END,  --	TerminationDate
/*
	CASE 
		WHEN C1.[Emp_Status] = 'T' AND C1.[Bas_Cov_End_Dt] != '00/00/0000'
			THEN C1.[Bas_Cov_End_Dt]
		WHEN C1.[Emp_Status] = 'T' AND C1.[Bas_Cov_End_Dt] = '00/00/0000'			
			THEN GETDATE() 
		ELSE
			NULL END,			--	Old TerminationDate Logic
*/
	CASE WHEN C1.[Emp_Status] = 'R' THEN C1.[Term_Date] ELSE NULL END,  --	RetirementDate
	CASE 
		WHEN C1.[Emp_Status] IN ('L','P') AND C1.[LOA_Start_Dt] != '00/00/0000' 
			THEN C1.[LOA_Start_Dt]
		ELSE
			NULL
		END,																		--	LeaveofAbsenceDate
	CASE WHEN C1.[Emp_Status] = 'D' THEN C1.[Term_Date] ELSE NULL END, 				-- 	DeathDate
	C1.[Date_FT],																	--	ClassDate
	--CASE WHEN C1.[Full_Part] = 1 THEN C1.[Date_FT] ELSE convert(varchar,getdate(),101) END,	
	C1.[Emplid],																	--	EmployerKey
--QC #3697
	C1.[State_Worked],																--OrgField1ID
--	CASE WHEN ISNULL(C1.[State_Worked],'') != '' THEN C1.[State_Worked] ELSE C2.[State_Worked] END,--OrgField1ID
	CASE WHEN ISNULL(C1.[Bus_Unit],'') != '' THEN C1.[Bus_Unit] ELSE C2.[Bus_Unit] END,--OrgField2ID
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
	CASE WHEN ISNULL(C1.[Location_2],'') != '' THEN C1.[Location_2] ELSE C2.[Location] END,	--InfoField1,
	C2.[EE_Region],	--InfoField2,
	CASE WHEN ISNULL(C1.[Jobcode_Desc],'') != '' THEN C1.[Jobcode_Desc] ELSE C2.[Jobcode_Descr] END,	--InfoField3
	C2.[EE_District],	--InfoField4
	CASE WHEN ISNULL(C1.[EE_Area],'') != '' THEN C1.[EE_Area] ELSE C2.[EE_Area] END,	--InfoField5
	CASE WHEN ISNULL(C1.[CA_Exempt_Identifier],'') != '' THEN C1.[CA_Exempt_Identifier] ELSE C2.[CA_Exempt_Identifier] END,	--InfoField6
	C1.[Acq_Cd],--InfoField7,
	--InfoField8,
	--IVRPin,
	CASE WHEN C1.[Full_Part] = 1 THEN C1.[Date_FT]
		 WHEN C1.[Full_Part] = 2 AND C1.[State_Worked] IN ('NY','HI') THEN C1.[Hire_Date] END,		--LocationChangeDate,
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
	TD #3657
	Class Logic for Caremark / CVS combined feed
*************************************************************************/
SET @varLogMsg = 'Class Logic for BAFF 2'

UPDATE	DI
SET		ClassID = '2'
FROM	BAFFInEmployees DI
		INNER JOIN DataInCVSCaremarkLife C1
			ON C1.SSN = DI.SSN
WHERE	C1.[mapJobsID] = @intJobsID
AND		C1.[Bus_Unit] IN ('HEADQ','DISTR','RXSRV','STORE')
AND		C1.[Emp_Status] IN ('A','L')
AND		C1.[Full_Part] = '1'
AND		C1.[Pay_Freq] = 'M'
--AND		C1.[FLSA] = 'N'
--AND		C1.[State_Worked] IN ('NY','HI')
--AND		C1.[CA_Exempt_Identifier] = 'LTDS'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

SET @varLogMsg = 'Class Logic for BAFF 1'


UPDATE	DI
SET		ClassID = '1'
FROM	BAFFInEmployees DI
		INNER JOIN DataInCVSCaremarkLife C1
			ON C1.SSN = DI.SSN
WHERE	C1.[mapJobsID] = @intJobsID
AND		C1.[Bus_Unit] IN ('HEADQ','DISTR','RXSRV','STORE')
AND		C1.[Emp_Status] IN ('A','L')
AND		C1.[Full_Part] = '1'
AND		C1.[Pay_Freq] in ('B','W')
AND		C1.[FLSA] = 'E'
--AND		C1.[State_Worked] IN ('NY','HI')
--AND		C1.[CA_Exempt_Identifier] = 'LTDS'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	

SET @varLogMsg = 'Class Logic for BAFF 5'

UPDATE	DI
SET		ClassID = '5'
FROM	BAFFInEmployees DI
		INNER JOIN DataInCVSCaremarkLife C1
			ON C1.SSN = DI.SSN
WHERE	C1.[mapJobsID] = @intJobsID
AND		C1.[Bus_Unit] IN ('HEADQ','DISTR','RXSRV','STORE')
AND		C1.[Emp_Status] IN ('A','L')
AND		C1.[Full_Part] = '1'
AND		C1.[Pay_Freq] in ('B','W')
AND		C1.[FLSA] = 'N'
--AND		C1.[State_Worked] IN ('NY','HI')
AND		C1.[CA_Exempt_Identifier] IS NULL
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	
	

SET @varLogMsg = 'Class Logic for BAFF 1'

UPDATE	DI
SET		ClassID = '1'
FROM	BAFFInEmployees DI
		INNER JOIN DataInCVSCaremarkLife C1
			ON C1.SSN = DI.SSN
WHERE	C1.[mapJobsID] = @intJobsID
AND		C1.[Bus_Unit] IN ('HEADQ','DISTR','RXSRV','STORE')
AND		C1.[Emp_Status] IN ('A','L')
AND		C1.[Full_Part] = '1'
--AND		C1.[Pay_Freq] in ('B','W')
--AND		C1.[FLSA] = 'N'
--AND		C1.[State_Worked] IN ('NY','HI')
AND		C1.[CA_Exempt_Identifier] = 'LTDS'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	


SET @varLogMsg = 'Class Logic for BAFF 7'

UPDATE	DI
SET		ClassID = '7'
FROM	BAFFInEmployees DI
		INNER JOIN DataInCVSCaremarkLife C1
			ON C1.SSN = DI.SSN
WHERE	C1.[mapJobsID] = @intJobsID
AND		C1.[Bus_Unit] IN ('HEADQ','DISTR','RXSRV','STORE')
AND		C1.[Emp_Status] IN ('A','L')
AND		C1.[Full_Part] = '2'
--AND		C1.[Pay_Freq] in ('B','W')
--AND		C1.[FLSA] = 'N'
AND		C1.[State_Worked] IN ('NY','HI')
--AND		C1.[CA_Exempt_Identifier] = 'LTDS'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	
	
SET @varLogMsg = 'Class Logic for BAFF 21'

UPDATE	DI
SET		ClassID = '21'
FROM	BAFFInEmployees DI
		INNER JOIN DataInCVSCaremarkLife C1
			ON C1.SSN = DI.SSN
WHERE	C1.[mapJobsID] = @intJobsID
AND		C1.[Bus_Unit] IN ('CMARK','CMRTL')
AND		C1.[Emp_Status] IN ('A','L')
AND		C1.[Full_Part] = '1'
AND		C1.[Pay_Freq] = 'M'
--AND		C1.[FLSA] = 'N'
--AND		C1.[State_Worked] IN ('NY','HI')
--AND		C1.[CA_Exempt_Identifier] = 'LTDS'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
				
	
SET @varLogMsg = 'Class Logic for BAFF 13'

UPDATE	DI
SET		ClassID = '13'
FROM	BAFFInEmployees DI
		INNER JOIN DataInCVSCaremarkLife C1
			ON C1.SSN = DI.SSN
WHERE	C1.[mapJobsID] = @intJobsID
AND		C1.[Bus_Unit] IN ('CMARK','CMRTL')
AND		C1.[Emp_Status] IN ('A','L')
AND		C1.[Full_Part] = '1'
AND		C1.[Pay_Freq] in ('B','W')
AND		C1.[FLSA] = 'E'
--AND		C1.[State_Worked] IN ('NY','HI')
--AND		C1.[CA_Exempt_Identifier] = 'LTDS'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
				
	
SET @varLogMsg = 'Class Logic for BAFF 19'

UPDATE	DI
SET		ClassID = '19'
FROM	BAFFInEmployees DI
		INNER JOIN DataInCVSCaremarkLife C1
			ON C1.SSN = DI.SSN
WHERE	C1.[mapJobsID] = @intJobsID
AND		C1.[Bus_Unit] IN ('CMARK','CMRTL')
AND		C1.[Emp_Status] IN ('A','L')
AND		C1.[Full_Part] = '1'
AND		C1.[Pay_Freq] in ('B','W')
AND		C1.[FLSA] = 'N'
--AND		C1.[State_Worked] IN ('NY','HI')
AND		C1.[CA_Exempt_Identifier] IS NULL
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
				
	
SET @varLogMsg = 'Class Logic for BAFF 19'

UPDATE	DI
SET		ClassID = '19'
FROM	BAFFInEmployees DI
		INNER JOIN DataInCVSCaremarkLife C1
			ON C1.SSN = DI.SSN
WHERE	C1.[mapJobsID] = @intJobsID
AND		C1.[Bus_Unit] IN ('CMARK','CMRTL')
AND		C1.[Emp_Status] IN ('A','L')
AND		C1.[Full_Part] = '1'
AND		C1.[Pay_Freq] in ('B','W')
AND		C1.[FLSA] = 'N'
--AND		C1.[State_Worked] IN ('NY','HI')
AND		C1.[CA_Exempt_Identifier] IS NULL
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
		
		
SET @varLogMsg = 'Class Logic for BAFF 13'

UPDATE	DI
SET		ClassID = '13'
FROM	BAFFInEmployees DI
		INNER JOIN DataInCVSCaremarkLife C1
			ON C1.SSN = DI.SSN
WHERE	C1.[mapJobsID] = @intJobsID
AND		C1.[Bus_Unit] IN ('CMARK','CMRTL')
AND		C1.[Emp_Status] IN ('A','L')
AND		C1.[Full_Part] = '1'
--AND		C1.[Pay_Freq] in ('B','W')
--AND		C1.[FLSA] = 'N'
--AND		C1.[State_Worked] IN ('NY','HI')
AND		C1.[CA_Exempt_Identifier] = 'LTDS'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	
	
SET @varLogMsg = 'Class Logic for BAFF 15'

UPDATE	DI
SET		ClassID = '15'
FROM	BAFFInEmployees DI
		INNER JOIN DataInCVSCaremarkLife C1
			ON C1.SSN = DI.SSN
WHERE	C1.[mapJobsID] = @intJobsID
AND		C1.[Bus_Unit] IN ('CMARK','CMRTL')
AND		C1.[Emp_Status] IN ('A','L')
AND		C1.[Full_Part] = '2'
--AND		C1.[Pay_Freq] in ('B','W')
--AND		C1.[FLSA] = 'N'
AND		C1.[State_Worked] IN ('NY','HI')
--AND		C1.[CA_Exempt_Identifier] = 'LTDS'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
		
/*************************************************************************
	END TD #3657 Class Logic for Caremark / CVS combined feed (Eligible Classes only)
*************************************************************************/

/*************************************************************************
	TD #3528
	CUSTOM CONVERSIONS BAFFInEmployees - SSN
*************************************************************************/

SET @varLogMsg = 'CUSTOM CONVERSIONS BAFFInEmployees - SSN'

UPDATE	DI
SET		SSN					=	LEFT(SSN,3) + '-' + Substring(SSN,4,2) + '-' + RIGHT(SSN,4)
FROM	BAFFInEmployees DI		
WHERE	DI.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		



/*************************************************************************
	TD #3528
	Mapping for BAFF Class 9
	
	TD #3657 
	Modified for CVS/Caremark Combination
*************************************************************************/	

SET @varLogMsg = 'Mapping for BAFF Class 9 - Ineligible CVS'

UPDATE	DI
SET 	ClassID = '9',
--QC# 3688 (BSG)
--		HireDate = convert(varchar,dateadd(d,-1,getdate()),101),
--		AdjustedHireDate = convert(varchar,getdate(),101),
		HireDate = convert(varchar,PC.HireDate,101),
		AdjustedHireDate = convert(varchar,PC.AdjustedHireDate,101),
		ClassDate = convert(varchar,getdate(),101),
		LocationChangeDate = convert(varchar,getdate(),101),
		AddressChangeDate = convert(varchar,getdate(),101)
FROM	BAFFInEmployees DI
		INNER JOIN DataInCVSCaremarkLife C1
			ON C1.SSN = replace(DI.SSN,'-','')
		INNER JOIN PersonsCampus PC
			ON DI.[SSN] = PC.[SSN]
		INNER JOIN camClasses CL
			ON CL.[eeClassID] = PC.[eeClassID]
WHERE	DI.[mapJobsID] = @intJobsID
AND		PC.[eePersonStatusID] = 14
AND		CL.[EmployerKey] IN ('1','2','5')
AND		DI.[ClassID] = '0'
--TD #3657 CVS
AND		C1.[Bus_Unit] IN ('HEADQ','DISTR','RXSRV','STORE')
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


--TD #3657 Caremark
SET @varLogMsg = 'Mapping for BAFF Class 23 - Ineligible CVS'

UPDATE	DI
SET 	ClassID = '23',
--QC# 3688 (BSG)
--		HireDate = convert(varchar,dateadd(d,-1,getdate()),101),
--		AdjustedHireDate = convert(varchar,getdate(),101),
		HireDate = convert(varchar,PC.HireDate,101),
		AdjustedHireDate = convert(varchar,PC.AdjustedHireDate,101),
		ClassDate = convert(varchar,getdate(),101),
		LocationChangeDate = convert(varchar,getdate(),101),
		AddressChangeDate = convert(varchar,getdate(),101)
FROM	BAFFInEmployees DI
		INNER JOIN DataInCVSCaremarkLife C1
			ON C1.SSN = replace(DI.SSN,'-','')
		INNER JOIN PersonsCampus PC
			ON DI.[SSN] = PC.[SSN]
		INNER JOIN camClasses CL
			ON CL.[eeClassID] = PC.[eeClassID]
WHERE	DI.[mapJobsID] = @intJobsID
AND		PC.[eePersonStatusID] = 14
AND		CL.[EmployerKey] IN ('13','19','21')
AND		DI.[ClassID] = '0'
AND		C1.[Bus_Unit] IN ('CMARK','CMRTL')
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		



/*************************************************************************
	TD #3528
	CUSTOM CONVERSIONS BAFFInEmployees - SSN
*************************************************************************/

SET @varLogMsg = 'CUSTOM CONVERSIONS BAFFInEmployees - SSN back to no dashes'

UPDATE	DI
SET		SSN					=	REPLACE(SSN,'-','')
FROM	BAFFInEmployees DI		
WHERE	DI.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		



/*************************************************************************
	Remove Invalid Records from BAFFInEmployees 
*************************************************************************/	

/** Moved to Error area **/


SET @varLogMsg = 'Remove Invalid Records from BAFFInEmployees  - HireDate = 00/00/0000'
	
-- TD #3528
-- Added left join to PersonsCampus to eliminate records from processing for "new" employees
-- if part time and not NY/HI
DELETE	EM
FROM	BAFFInEmployees	EM
		INNER JOIN DataInCVSCaremarkLife C1
			ON 	C1.mapJobsID 	= 	EM.mapJobsID
			AND C1.SSN			=	EM.SSN
		LEFT JOIN PersonsCampus PC
			ON PC.SSN = C1.SSN			
WHERE 	EM.[mapJobsID] = @intJobsID
AND		ISNULL(EM.[HireDate],'00/00/0000') = '00/00/0000'
AND 	(C1.[Full_Part] != 1 OR C1.[Emp_Status] != 'A')
-- DO NOT LOAD PART TIME UNLESS STATE WORKED (EmployersLocationName at this stage)
-- IS NY or HI
AND		ISNULL(C1.[State_Worked],'') NOT IN ('NY','HI')
AND		PC.SSN IS NOT NULL
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	
-- TD #3528
-- Added left join to PersonsCampus to eliminate records from processing for "new" employees
-- if part time and not NY/HI
SET @varLogMsg = 'Remove Invalid Records from BAFFInEmployees  - New Part Time Not in NY,HI'

DELETE	EM
FROM	BAFFInEmployees	EM
		INNER JOIN DataInCVSCaremarkLife C1
			ON 	C1.mapJobsID 	= 	EM.mapJobsID
			AND C1.SSN			=	EM.SSN
		LEFT JOIN PersonsCampus PC
			ON PC.SSN = C1.SSN
WHERE 	EM.[mapJobsID] = @intJobsID
AND 	(C1.[Full_Part] = 2)
AND		C1.[State_Worked] NOT IN ('NY','HI')
AND		PC.SSN IS NOT NULL
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


SET @varLogMsg = 'Remove Records from BAFFInEmployees  - PersonStatusID = S'

DELETE	EM
FROM	BAFFInEmployees	EM
		INNER JOIN DataInCVSCaremarkLife C1
			ON 	C1.mapJobsID 	= 	EM.mapJobsID
			AND C1.SSN			=	EM.SSN
WHERE 	EM.[mapJobsID] = @intJobsID
AND		EM.[PersonStatusID] = 'S'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	
	
-- TD #3512
SET @varLogMsg = 'Remove Records from BAFFInEmployees  - Union Identification not blank or 876'

DELETE	EM
FROM	BAFFInEmployees	EM
		INNER JOIN DataInCVSCaremarkLife C1
			ON 	C1.mapJobsID 	= 	EM.mapJobsID
			AND C1.SSN			=	EM.SSN
WHERE 	EM.[mapJobsID] = @intJobsID
AND		ISNULL(C1.[Union_Ind],'') not in ('','876')
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	
	
	
	
SET @varLogMsg = 'Set Active Records from BAFFInEmployees with HireDate = 00/00/0000 to NULL'

UPDATE	EM
SET		HireDate = NULL
FROM	BAFFInEmployees	EM
WHERE 	EM.[mapJobsID] = @intJobsID
AND		EM.[HireDate]  	= '00/00/0000'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
		

SET @varLogMsg = 'Remove Invalid Records from BAFFInEmployees  - ClassID = 0'

DELETE
FROM	BAFFInEmployees 
WHERE 	[mapJobsID] = @intJobsID
AND		ClassID = '0'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	
	


/*************************************************************************
	CUSTOM CONVERSIONS BAFFInEmployees
*************************************************************************/
SET @varLogMsg = 'CUSTOM CONVERSIONS -- DataInBAFFEmployees'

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
									WHEN PersonStatusID in ('L','P') THEN '4'
									WHEN PersonStatusID = 'T' THEN '1'
									WHEN PersonStatusID = 'D' THEN '2'
									WHEN PersonStatusID = 'R' THEN '3'
								ELSE NULL END						
FROM	BAFFInEmployees DI		
WHERE	DI.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

SET @varLogMsg = 'CUSTOM CONVERSIONS -- DataInBAFFEmployees - replace invalid phone #000-000-0000 with NULL'

UPDATE	DI
SET		HomePhone	=	NULL
FROM	BAFFInEmployees DI		
WHERE	DI.[mapJobsID] = @intJobsID
AND		DI.[HomePhone] = '000-000-0000'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	
	
SET @varLogMsg = 'CUSTOM CONVERSIONS -- DataInBAFFEmployees - replace invalid phone #. with NULL'

UPDATE	DI
SET		HomePhone	=	NULL
FROM	BAFFInEmployees DI		
WHERE	DI.[mapJobsID] = @intJobsID
AND		DI.[HomePhone] LIKE '%.%'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	

SET @varLogMsg = 'CUSTOM CONVERSIONS -- DataInBAFFEmployees - replace invalid phone #cel with NULL'

UPDATE	DI
SET		HomePhone	=	NULL
FROM	BAFFInEmployees DI		
WHERE	DI.[mapJobsID] = @intJobsID
AND		DI.[HomePhone] LIKE '%cel%'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
			

SET @varLogMsg = 'CUSTOM CONVERSIONS -- DataInBAFFEmployees - replace invalid phone length with NULL'

UPDATE	DI
SET		HomePhone	=	NULL
FROM	BAFFInEmployees DI		
WHERE	DI.[mapJobsID] = @intJobsID
AND		Len(DI.[HomePhone]) in (8,11)
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

SET @varLogMsg = 'CUSTOM CONVERSIONS -- DataInBAFFEmployees - replace invalid phone x with NULL'

UPDATE	DI
SET		HomePhone	=	NULL
FROM	BAFFInEmployees DI		
WHERE	DI.[mapJobsID] = @intJobsID
AND		DI.[HomePhone] LIKE '%x%'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

SET @varLogMsg = 'CUSTOM CONVERSIONS -- DataInBAFFEmployees - replace invalid phone ijo with NULL'

UPDATE	DI
SET		HomePhone	=	NULL
FROM	BAFFInEmployees DI		
WHERE	DI.[mapJobsID] = @intJobsID
AND		DI.[HomePhone] LIKE '%ijo%'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

SET @varLogMsg = 'CUSTOM CONVERSIONS -- DataInBAFFEmployees - Set TerminationDate to NULL when 00/00/0000 for Terms'

UPDATE	DI
SET		TerminationDate	=	NULL
FROM	BAFFInEmployees DI		
WHERE	DI.[mapJobsID] = @intJobsID
AND		DI.[TerminationDate] = '00/00/0000'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

SET @varLogMsg = 'CUSTOM CONVERSIONS -- DataInBAFFEmployees - Set LocationChangeDate to NULL when 00/00/0000 '

UPDATE	DI
SET		LocationChangeDate	=	HireDate
FROM	BAFFInEmployees DI		
WHERE	DI.[mapJobsID] = @intJobsID
AND		DI.[LocationChangeDate] = '00/00/0000'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

SET @varLogMsg = 'CUSTOM CONVERSIONS -- DataInBAFFEmployees - Set LeaveOfAbsenceReturnDate to Run date'

UPDATE	DI
SET		LeaveOfAbsenceReturnDate	=	convert(varchar,getdate(),101),
		LeaveofAbsenceDate			=	convert(varchar,P.LeaveofAbsenceDate,101)
FROM	BAFFInEmployees DI		
				INNER JOIN PersonsCampus AS P 	ON	P.[mapJobsID]	=	DI.[mapJobsID]
												AND	P.[SSN]			=	DI.[SSN]
												AND	P.[eePersonStatusID]	=	4
WHERE	DI.[mapJobsID] = @intJobsID
AND		DI.[PersonStatusID] = '14'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		

SET @varLogMsg = 'CUSTOM CONVERSIONS -- DataInBAFFEmployees - Set Termnination Date to Campus term date if already term-ed in campus'

UPDATE	DI
SET		TerminationDate	=	convert(varchar,P.TerminationDate,101)
FROM	BAFFInEmployees DI		
				INNER JOIN PersonsCampus AS P 	ON	P.[mapJobsID]	=	DI.[mapJobsID]
												AND	P.[SSN]			=	DI.[SSN]
												AND	P.[eePersonStatusID]	=	1
WHERE	DI.[mapJobsID] = @intJobsID
AND		DI.[PersonStatusID] = '1'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


/*************************************************************************
	Remove Invalid Records from BAFFInEmployees 
*************************************************************************/
/*
SET @varLogMsg = 'Error Invalid Records from BAFFInEmployees  - HireDate = 00/00/0000'

UPDATE	EM
SET		ErrorFlag = '9901'
FROM	BAFFInEmployees EM
WHERE 	[mapJobsID] = @intJobsID
AND		HireDate = '00/00/0000'
AND		PersonStatusID != '14'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
*/	
	
SET @varLogMsg = 'Error Invalid Records from BAFFInEmployees  - ClassID = 0'

UPDATE	EM
SET		ErrorFlag = '9902'
FROM	BAFFInEmployees EM
WHERE 	[mapJobsID] = @intJobsID
AND		ClassID = '0'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	
SET @varLogMsg = 'Error Invalid Records from BAFFInEmployees  - ClassID = 0'

UPDATE	EM
SET		ErrorFlag = '9903'
FROM	BAFFInEmployees EM
				INNER JOIN PersonsCampus AS P 	ON	P.[mapJobsID]	=	EM.[mapJobsID]
												AND	P.[SSN]			=	EM.[SSN]
												AND	P.[eePersonStatusID]	=	2
WHERE 	EM.[mapJobsID] = @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	

/*************************************************************************
	TD #3657
	Check Registry Key to Error Out Caremark EE from file
*************************************************************************/
DECLARE @varCVSCaremarkH01_ErrorCaremark_EE as varchar(255)

EXEC sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'CVSCaremarkH01_ErrorCaremark_EE', @varCVSCaremarkH01_ErrorCaremark_EE OUTPUT

IF(@varCVSCaremarkH01_ErrorCaremark_EE = '1')
BEGIN

	SET @varLogMsg = 'Error Records from BAFFInEmployees  - Caremark'

	UPDATE	EM
	SET		ErrorFlag = '9904'
	FROM	BAFFInEmployees EM
					INNER JOIN DataInCVSCaremarkLife C1
						ON C1.SSN = EM.SSN
	WHERE 	EM.[mapJobsID] = @intJobsID
	AND		C1.[Bus_Unit] IN ('CMARK','CMRTL')
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	
END
ELSE
BEGIN

	SET @varLogMsg = 'Do not Error Records from BAFFInEmployees  - Caremark'
	
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		
	
END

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
		BAFF ONLY - Process only changed data since last time
*************************************************************************/
/*
IF(@intTrackChanges > 0)
	BEGIN
	
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Start Change Analysis'
		
		EXEC [dbo].[sp_br_Detect_Demographic_Change_Info_BAFF]
			@intEmployersID 			=	@intEmployersID, 
			@intJobsID 					=	@intJobsID,
			@intFileLoadLogID			=	@intLogLoadID,
			@intTestMode				=	@intTestMode,
			@vcSourceInTableName		=	'BAFFInEmployees',
			@vcTableName				=	'DataInBAFFEmployees',
			@vcArchiveTableName			=	'ArchiveDataInBAFFEmployees',
			@vcArchiveHistoryTableName	=	'ArchiveDataInBAFFEmployeesHistory'


	END
*/

/*************************************************************************
CONVERSION
*************************************************************************/
SET @varLogMsg = 'Conversions'

EXEC sp_ec_codecheck_EmployersLocationname_Prior_Conversion	@intEmployersID, @intJobsID, 'BAFFInEmployees', 			'EmployersLocationName'
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'sp_ec_codecheck_EmployersLocationname_Prior_Conversion BAFFInEmployees', 1, -1, @@ERROR
	

EXEC sp_conversion_BAFF					@intEmployersID, @intJobsID, @intLogLoadID




IF @@ERROR != 0 
	BEGIN
		SET		@intError = 1
		GOTO 	ERRORHANDLER
	END
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
		Default new hire ClassDate to HireDate
*************************************************************************/
SET @varLogMsg = 'Default New Hire Logic'

EXEC sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'DefaultNHClassDateToHireDate', @vcDefaultNHClassDateToHireDate OUTPUT

IF 	ISNULL(@vcDefaultNHClassDateToHireDate, '0') = '1'
	BEGIN
		--	New Hire
		UPDATE	E
		SET		[ClassDate] = E.[HireDate]
		FROM	BAFFInEmployees AS E
				LEFT JOIN PersonsCampus AS P 	ON	P.[mapJobsID]	=	E.[mapJobsID]
												AND	P.[SSN]			=	E.[SSN]
		WHERE	E.[mapJobsID] = @intJobsID
		AND		P.[SSN] IS Null
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Default new hire ClassDate to HireDate - New Hire', 1, -1, @@ERROR
		
		-- 	Rehire
		UPDATE	E
		SET		[ClassDate] = E.[HireDate]
		FROM	BAFFInEmployees AS E
				INNER JOIN PersonsCampus AS P 	ON	P.[mapJobsID]	=	E.[mapJobsID]
												AND	P.[SSN]			=	E.[SSN]
												AND	P.[eePersonStatusID]	!=	14
												AND	E.[PersonStatusID]		=	'14'
		WHERE	E.[mapJobsID] = @intJobsID
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Default new hire ClassDate to HireDate - ReHire', 1, -1, @@ERROR
	END
	


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 1
		GOTO 	ERRORHANDLER
	END
	
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
		Set ClassDate, Location date to HireDate if hire date > class date
*************************************************************************/
SET @varLogMsg = 'Set New Class date Logic'

EXEC sp_mapGetDBRegValue @intEmployersID, @intJobsID, 'DefaultClassDateToHireDateWhenGreater', @DefaultClassDateToHireDateWhenGreater OUTPUT

IF 	ISNULL(@DefaultClassDateToHireDateWhenGreater, '0') = '1'
	BEGIN
		UPDATE	E
		SET		[ClassDate] 			= 	E.[HireDate],
				[LocationChangeDate] 	= 	E.[HireDate]
		FROM	BAFFInEmployees AS E
		WHERE	E.[mapJobsID] = @intJobsID
		AND		(CAST(E.[HireDate] AS DATETIME)	>	CAST(E.[ClassDate] AS DATETIME))
			EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Default new hire ClassDate to HireDate - New Hire', 1, -1, @@ERROR
		
	END
	

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 1
		GOTO 	ERRORHANDLER
	END
	
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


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
	Persons
*************************************************************************/
SET @varLogMsg = 'sp_populate_Persons'

EXEC sp_populate_Persons 					@intEmployersID, @intJobsID
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		




/*************************************************************************
	Call customized code for inbound job
*************************************************************************/
SET @varLogMsg = 'sp_update_MapperData'

EXEC sp_update_MapperData					@intEmployersID, @intJobsID
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR		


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
