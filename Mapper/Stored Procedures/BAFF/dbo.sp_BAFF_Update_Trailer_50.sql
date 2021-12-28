CREATE PROCEDURE stage.sp_BAFF_Update_Trailer_50
								(
								@intEmployersID 	as int, 
								@intJobsID 			as int,
								@intFileLoadLogID	as int
								)

AS

/******************************************************************
Purpose :	This Proc will 

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Christopher Richards		$Date

History:	Hung Bui					03/24/2003
										5.0
			Hung Bui					04/09/2003
										New fields

Notes:		

Sample:

exec 	sp_BAFF_Update_Trailer_50	54, 211, -1
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE @intCountEmployees						int
DECLARE	@intCountSalaryIllustration				int
DECLARE	@intCountCOBCoverage					int
DECLARE @intCountEmployeeCoverage				int
DECLARE @intCountEmployeeTerminationCoverage	int
DECLARE @intCountEmployeePendingCoverage 		int
DECLARE @intCountDependents						int
DECLARE	@intCountDependentAdditionalInfo		int
DECLARE @intCountDependentCoverage				int
DECLARE @intCountDependentTerminationCoverage	int
DECLARE @intCountBenCovgPct						int
DECLARE @intCountOrgField1						int
DECLARE @intCountOrgField2						int
DECLARE @intCountOrgField3						int
DECLARE @intCountOrgField4						int
DECLARE @intCountOrgField5						int
DECLARE @intCountOrgField6						int
DECLARE @intCountOrgField7						int
DECLARE @intCountOrgField8						int
DECLARE @intCountOrgField9						int

DECLARE @intCountEmployeeAdditionalInfo			int
DECLARE	@intCountCOBCoverageAssignment			int
DECLARE	@intCountNextYearSalary					int


/**********************
*****	Trailer  ******
**********************/
--Delete the Old Trailer
DELETE 
FROM 	DataOutBAFFTrailer
WHERE 	mapEmployersID = @intEmployersID
AND 	mapJobsID = @intJobsID


--Get Counts of the Records
SELECT 	@intCountEmployees = ISNULL(Count(*), 0)
FROM 	DataOutBAFFEmployees
WHERE 	mapEmployersID = @intEmployersID
AND 	mapJobsID = @intJobsID
AND 	(ErrorFlag IS NULL OR ErrorFlag <= 0)

SELECT	@intCountSalaryIllustration = ISNULL(Count(*), 0)
FROM	DataOutBAFFSalaryIllustration
WHERE 	mapEmployersID = @intEmployersID
AND 	mapJobsID = @intJobsID
AND 	(ErrorFlag IS NULL OR ErrorFlag <= 0)

SELECT	@intCountCOBCoverage = ISNULL(Count(*), 0)
FROM	DataOutBAFFCOBCoverage
WHERE 	mapEmployersID = @intEmployersID
AND 	mapJobsID = @intJobsID
AND 	(ErrorFlag IS NULL OR ErrorFlag <= 0)

SELECT 	@intCountEmployeeCoverage = ISNULL(Count(*), 0)
FROM 	DataOutBAFFEmployeeCoverage
WHERE 	mapEmployersID = @intEmployersID
AND 	mapJobsID = @intJobsID
AND 	(ErrorFlag IS NULL OR ErrorFlag <= 0)
	
SELECT 	@intCountEmployeePendingCoverage = ISNULL(Count(*), 0)
FROM 	DataOutBAFFEmployeePendingCoverage
WHERE 	mapEmployersID = @intEmployersID
AND 	mapJobsID = @intJobsID
AND 	(ErrorFlag IS NULL OR ErrorFlag <= 0)

SELECT 	@intCountEmployeeTerminationCoverage = ISNULL(Count(*), 0)
FROM 	DataOutBAFFEmployeeTerminationCoverage
WHERE 	mapEmployersID = @intEmployersID
AND 	mapJobsID = @intJobsID
AND 	(ErrorFlag IS NULL OR ErrorFlag <= 0)

SELECT 	@intCountDependents = ISNULL(Count(*), 0)
FROM 	DataOutBAFFDependents
WHERE 	mapEmployersID = @intEmployersID
AND 	mapJobsID = @intJobsID
AND 	(ErrorFlag IS NULL OR ErrorFlag <= 0)

SELECT	@intCountDependentAdditionalInfo = ISNULL(Count(*), 0)
FROM 	DataOutBAFFDependentAdditionalInfo
WHERE 	mapEmployersID = @intEmployersID
AND 	mapJobsID = @intJobsID
AND 	(ErrorFlag IS NULL OR ErrorFlag <= 0)

SELECT 	@intCountDependentCoverage = ISNULL(Count(*), 0)
FROM 	DataOutBAFFDependentCoverage
WHERE 	mapEmployersID = @intEmployersID
AND 	mapJobsID = @intJobsID
AND 	(ErrorFlag IS NULL OR ErrorFlag <= 0)

SELECT 	@intCountDependentTerminationCoverage = ISNULL(Count(*), 0)
FROM 	DataOutBAFFDependentTerminationCoverage
WHERE 	mapEmployersID = @intEmployersID
AND 	mapJobsID = @intJobsID
AND 	(ErrorFlag IS NULL OR ErrorFlag <= 0)

SELECT 	@intCountBenCovgPct = ISNULL(Count(*), 0)
FROM 	DataOutBAFFBeneficiaryCoveragePercents
WHERE 	mapEmployersID = @intEmployersID
AND 	mapJobsID = @intJobsID
AND 	(ErrorFlag IS NULL OR ErrorFlag <= 0)

SELECT 	@intCountOrgField1 = ISNULL(Count(*), 0)
FROM 	DataOutBAFFOrgField
WHERE 	mapEmployersID = @intEmployersID
AND 	mapJobsID = @intJobsID
AND		RecordType = 'O1'
AND 	(ErrorFlag IS NULL OR ErrorFlag <= 0)

SELECT 	@intCountOrgField2 = ISNULL(Count(*), 0)
FROM 	DataOutBAFFOrgField
WHERE 	mapEmployersID = @intEmployersID
AND 	mapJobsID = @intJobsID
AND		RecordType = 'O2'
AND 	(ErrorFlag IS NULL OR ErrorFlag <= 0)

SELECT 	@intCountOrgField3 = ISNULL(Count(*), 0)
FROM 	DataOutBAFFOrgField
WHERE 	mapEmployersID = @intEmployersID
AND 	mapJobsID = @intJobsID
AND		RecordType = 'O3'
AND 	(ErrorFlag IS NULL OR ErrorFlag <= 0)

SELECT 	@intCountOrgField4 = ISNULL(Count(*), 0)
FROM 	DataOutBAFFOrgField
WHERE 	mapEmployersID = @intEmployersID
AND 	mapJobsID = @intJobsID
AND		RecordType = 'O4'
AND 	(ErrorFlag IS NULL OR ErrorFlag <= 0)

SELECT 	@intCountOrgField5 = ISNULL(Count(*), 0)
FROM 	DataOutBAFFOrgField
WHERE 	mapEmployersID = @intEmployersID
AND 	mapJobsID = @intJobsID
AND		RecordType = 'O5'
AND 	(ErrorFlag IS NULL OR ErrorFlag <= 0)

SELECT 	@intCountOrgField6 = ISNULL(Count(*), 0)
FROM 	DataOutBAFFOrgField
WHERE 	mapEmployersID = @intEmployersID
AND 	mapJobsID = @intJobsID
AND		RecordType = 'O6'
AND 	(ErrorFlag IS NULL OR ErrorFlag <= 0)

SELECT 	@intCountOrgField7 = ISNULL(Count(*), 0)
FROM 	DataOutBAFFOrgField
WHERE 	mapEmployersID = @intEmployersID
AND 	mapJobsID = @intJobsID
AND		RecordType = 'O7'
AND 	(ErrorFlag IS NULL OR ErrorFlag <= 0)

SELECT 	@intCountOrgField8 = ISNULL(Count(*), 0)
FROM 	DataOutBAFFOrgField
WHERE 	mapEmployersID = @intEmployersID
AND 	mapJobsID = @intJobsID
AND		RecordType = 'O8'
AND 	(ErrorFlag IS NULL OR ErrorFlag <= 0)

SELECT 	@intCountOrgField9 = ISNULL(Count(*), 0)
FROM 	DataOutBAFFOrgField
WHERE 	mapEmployersID = @intEmployersID
AND 	mapJobsID = @intJobsID
AND		RecordType = 'O9'
AND 	(ErrorFlag IS NULL OR ErrorFlag <= 0)

SELECT 	@intCountEmployeeAdditionalInfo = ISNULL(Count(*), 0)
FROM 	DataOutBAFFEmployeeAdditionalInformation
WHERE 	mapEmployersID = @intEmployersID
AND 	mapJobsID = @intJobsID
AND 	(ErrorFlag IS NULL OR ErrorFlag <= 0)

SELECT 	@intCountCOBCoverageAssignment = ISNULL(Count(*), 0)
FROM 	DataOutBAFFCOBCoverageAssignment 
WHERE 	mapEmployersID = @intEmployersID
AND 	mapJobsID = @intJobsID
AND 	(ErrorFlag IS NULL OR ErrorFlag <= 0)

SELECT 	@intCountNextYearSalary = ISNULL(Count(*), 0)
FROM 	DataOutBAFFNextYearSalaries 
WHERE 	mapEmployersID = @intEmployersID
AND 	mapJobsID = @intJobsID
AND 	(ErrorFlag IS NULL OR ErrorFlag <= 0)

--Insert the new Trailer
INSERT 	INTO DataOutBAFFTrailer(
		mapEmployersID,
		mapJobsID,
		mapFileLoadLogID,
		RecordType,
		EmpRecordType,
		EmpRecordCount,
		EmpCovgRecordType,
		EmpCovgRecordCount,
		DepRecordType,
		DepRecordCount,
		DepCovgRecordType,
		DepCovgRecordCount,
		BenCovgPctRecordType,
		BenCovgPctRecordCount,
		[OrgField1Type],
		[OrgField1Count],
		[OrgField2Type],
		[OrgField2Count],
		[OrgField3Type],
		[OrgField3Count],
		[OrgField4Type],
		[OrgField4Count],
		[OrgField5Type],
		[OrgField5Count],
		[OrgField6Type],
		[OrgField6Count],
		[OrgField7Type],
		[OrgField7Count],
		[OrgField8Type],

		[OrgField8Count],
		[OrgField9Type],
		[OrgField9Count],
		EmpPendCovgRecordType,
		EmpPendCovgRecordCount,

		EmpTermCovgRecordType,
		EmpTermCovgRecordCount,
		DepTermCovgRecordType,
		DepTermCovgRecordCount,

		[SalIllRecordType],
		[SalIllRecordCount],
		[COBRecordType],
		[COBRecordCount],
		[DepAddInfoRecordType],
		[DepAddInfoRecordCount]
		)

VALUES
		(
		@intEmployersID,
		@intJobsID,
		@intFileLoadLogID,
		'TR',
		'EM',
		CAST(@intCountEmployees AS VARCHAR),
		'EC',
		CAST(@intCountEmployeeCoverage AS VARCHAR),
		'DE',
		CAST(@intCountDependents AS VARCHAR),
		'DC',
		CAST(@intCountDependentCoverage AS VARCHAR),
		'BP',
		CAST(@intCountBenCovgPct AS VARCHAR),
		'O1',
		CAST(@intCountOrgField1 AS VARCHAR),
		'O2',
		CAST(@intCountOrgField2 AS VARCHAR),
		'O3',
		CAST(@intCountOrgField3 AS VARCHAR),
		'O4',
		CAST(@intCountOrgField4 AS VARCHAR),
		'O5',
		CAST(@intCountOrgField5 AS VARCHAR),
		'O6',
		CAST(@intCountOrgField6 AS VARCHAR),
		'O7',
		CAST(@intCountOrgField7 AS VARCHAR),
		'O8',
		CAST(@intCountOrgField8 AS VARCHAR),
		'O9',
		CAST(@intCountOrgField9 AS VARCHAR),
		'CP',
		CAST(@intCountEmployeePendingCoverage AS VARCHAR),
		'TE',
		CAST(@intCountEmployeeTerminationCoverage AS VARCHAR),
		'TD',
		CAST(@intCountDependentTerminationCoverage AS VARCHAR),
		'SI',
		CAST(@intCountSalaryIllustration AS VARCHAR),
		'CB',
		CAST(@intCountCOBCoverage AS VARCHAR),
		'DA',
		CAST(@intCountDependentAdditionalInfo AS VARCHAR)
		)


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END

RETURN

ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Updating the Trailer'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
