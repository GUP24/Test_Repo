CREATE PROCEDURE stage.sp_Initialize_MKI_Demo_Load_Data	(
																@intEmployersID 	as int,
																@intJobsID 			as int,
																@intFileLoadLogID	as int
															)

AS

/******************************************************************
Purpose :   This store procedure is use to load a standard BAFF Demograpic changes inbound data

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Thuy Bui			12/31/2004

History:	Thuy Bui			12/31/2004		Created	
			Thuy Bui			01/11/2004		MKI can send the word "NULL" in fields.
			
			Richard W Collins	08/11/2008		Removed Linked Servers for SQL 2005 conversion
*******************************************************************/

DECLARE	@intError				int

DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)
DECLARE @varSql		 			varchar(8000)	/* Store SQL string to execute */

/*
	DECLARE @intEmployersID int
	DECLARE @intJobsID		int
	SET @intEmployersID 	= 	65		
	SET @intJobsID 			= 	625
*/

SET NOCOUNT ON


/******************************************************************
		Get current Persons data from Campus
*******************************************************************/
/*
EXEC	[dbo].[sp_dt_Out_GetCampusPersonTableEmployerKey_Truncate]	@intEmployersId,
																	@intJobsId,
																	@intFileLoadLogID 	
																	
IF @@ERROR != 0 
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
																	
*/
/******************************************************************
		Initialize "unchanged" fields with data from Campus
		Persons
*******************************************************************/
DECLARE Csr CURSOR FOR

SELECT 	MapperTableName,
		MapperFieldName,
		CampusTableName,
		CampusFieldName
FROM    carMKIDemoLoad    

DECLARE
		@vcMapperTableName	AS varchar(50),
		@vcMapperFieldName	AS varchar(50),
		@vcCampusTableName	AS varchar(50),
		@vcCampusFieldName	AS varchar(50)

OPEN Csr

FETCH NEXT FROM Csr INTO @vcMapperTableName, @vcMapperFieldName, @vcCampusTableName, @vcCampusFieldName

WHILE (@@fetch_status <> -1)
BEGIN

    IF (@@FETCH_STATUS <> -2)

    BEGIN
		SET @varSql =
			'
			UPDATE	tn
			SET		[' + @vcMapperFieldName + '] = PC.[' + @vcCampusFieldName + ']
			FROM	' + @vcMapperTableName + ' AS tn
					INNER JOIN ' + @vcCampusTableName + ' AS PC	ON	PC.[mapJobsID]	=	tn.[mapJobsID]
																AND	PC.[SSN]		=	tn.[SSN]
			WHERE	tn.[mapJobsID] = ' + CAST(@intJobsId AS varchar) + '
			AND		(
						tn.[' + @vcMapperFieldName + '] 		IS 		NULL 			OR
						tn.[' + @vcMapperFieldName + '] 		=		''01/01/1900'' 	OR
						tn.[' + @vcMapperFieldName + '] 		LIKE	''9999%''		OR
						UPPER(tn.[' + @vcMapperFieldName + '])	=		''NULL''
					)
			'

			--Print (@varSQL)
			EXEC(@varSql)
    END

	FETCH NEXT FROM Csr INTO @vcMapperTableName, @vcMapperFieldName, @vcCampusTableName, @vcCampusFieldName
    
END

CLOSE Csr
DEALLOCATE Csr
																	
IF @@ERROR != 0 
	BEGIN
		SET @intError = 2
		GOTO ERRORHANDLER
	END
																	

/******************************************************************
		Initialize "unchanged" fields with data from Campus
		PersonInfoValue
*******************************************************************/
UPDATE	tn
SET		[InfoField1]	=	PIV.[InfoField1]
FROM	BAFFInEmployees AS tn
		INNER JOIN PersonsCampus AS P			ON	P.[mapJobsID]		=	tn.[mapJobsID]
												AND	P.[SSN]				=	tn.[SSN]
		INNER JOIN PersonInfoValueCampus AS PIV	ON	PIV.[mapJobsID]		=	P.[mapJobsID]
												AND	PIV.[EmployersID]	=	P.[EmployersID]
												AND	PIV.[PersonsID]		=	P.[PersonsID]
												AND	PIV.[InfoField1]	IS	NOT NULL
WHERE	tn.[mapJobsID]	=	@intJobsID
AND		(
			tn.[InfoField1]			IS 	NULL 	OR
			UPPER(tn.[InfoField1]) 	= 	'NULL'
		)


UPDATE	tn
SET		[InfoField2]	=	PIV.[InfoField2]
FROM	BAFFInEmployees AS tn
		INNER JOIN PersonsCampus AS P			ON	P.[mapJobsID]		=	tn.[mapJobsID]
												AND	P.[SSN]				=	tn.[SSN]
		INNER JOIN PersonInfoValueCampus AS PIV	ON	PIV.[mapJobsID]		=	P.[mapJobsID]
												AND	PIV.[EmployersID]	=	P.[EmployersID]
												AND	PIV.[PersonsID]		=	P.[PersonsID]
												AND	PIV.[InfoField2]	IS	NOT NULL
WHERE	tn.[mapJobsID]	=	@intJobsID
AND		(
			tn.[InfoField2]			IS 	NULL 	OR
			UPPER(tn.[InfoField2]) 	= 	'NULL'
		)


UPDATE	tn
SET		[InfoField3]	=	PIV.[InfoField3]
FROM	BAFFInEmployees AS tn
		INNER JOIN PersonsCampus AS P			ON	P.[mapJobsID]		=	tn.[mapJobsID]
												AND	P.[SSN]				=	tn.[SSN]
		INNER JOIN PersonInfoValueCampus AS PIV	ON	PIV.[mapJobsID]		=	P.[mapJobsID]
												AND	PIV.[EmployersID]	=	P.[EmployersID]
												AND	PIV.[PersonsID]		=	P.[PersonsID]
												AND	PIV.[InfoField3]	IS	NOT NULL
WHERE	tn.[mapJobsID]	=	@intJobsID
AND		(
			tn.[InfoField3]			IS 	NULL 	OR
			UPPER(tn.[InfoField3]) 	= 	'NULL'
		)


UPDATE	tn
SET		[InfoField4]	=	PIV.[InfoField4]
FROM	BAFFInEmployees AS tn
		INNER JOIN PersonsCampus AS P			ON	P.[mapJobsID]		=	tn.[mapJobsID]
												AND	P.[SSN]				=	tn.[SSN]
		INNER JOIN PersonInfoValueCampus AS PIV	ON	PIV.[mapJobsID]		=	P.[mapJobsID]
												AND	PIV.[EmployersID]	=	P.[EmployersID]
												AND	PIV.[PersonsID]		=	P.[PersonsID]
												AND	PIV.[InfoField4]	IS	NOT NULL
WHERE	tn.[mapJobsID]	=	@intJobsID
AND		(
			tn.[InfoField4]			IS 	NULL 	OR
			UPPER(tn.[InfoField4]) 	= 	'NULL'
		)


UPDATE	tn
SET		[InfoField5]	=	PIV.[InfoField5]
FROM	BAFFInEmployees AS tn
		INNER JOIN PersonsCampus AS P			ON	P.[mapJobsID]		=	tn.[mapJobsID]
												AND	P.[SSN]				=	tn.[SSN]
		INNER JOIN PersonInfoValueCampus AS PIV	ON	PIV.[mapJobsID]		=	P.[mapJobsID]
												AND	PIV.[EmployersID]	=	P.[EmployersID]
												AND	PIV.[PersonsID]		=	P.[PersonsID]
												AND	PIV.[InfoField5]	IS	NOT NULL
WHERE	tn.[mapJobsID]	=	@intJobsID
AND		(
			tn.[InfoField5]			IS 	NULL 	OR
			UPPER(tn.[InfoField5]) 	= 	'NULL'
		)


UPDATE	tn
SET		[InfoField6]	=	PIV.[InfoField6]
FROM	BAFFInEmployees AS tn
		INNER JOIN PersonsCampus AS P			ON	P.[mapJobsID]		=	tn.[mapJobsID]
												AND	P.[SSN]				=	tn.[SSN]
		INNER JOIN PersonInfoValueCampus AS PIV	ON	PIV.[mapJobsID]		=	P.[mapJobsID]
												AND	PIV.[EmployersID]	=	P.[EmployersID]
												AND	PIV.[PersonsID]		=	P.[PersonsID]
												AND	PIV.[InfoField6]	IS	NOT NULL
WHERE	tn.[mapJobsID]	=	@intJobsID
AND		(
			tn.[InfoField6]			IS 	NULL 	OR
			UPPER(tn.[InfoField6]) 	= 	'NULL'
		)


UPDATE	tn
SET		[InfoField7]	=	PIV.[InfoField7]
FROM	BAFFInEmployees AS tn
		INNER JOIN PersonsCampus AS P			ON	P.[mapJobsID]		=	tn.[mapJobsID]
												AND	P.[SSN]				=	tn.[SSN]
		INNER JOIN PersonInfoValueCampus AS PIV	ON	PIV.[mapJobsID]		=	P.[mapJobsID]
												AND	PIV.[EmployersID]	=	P.[EmployersID]
												AND	PIV.[PersonsID]		=	P.[PersonsID]
												AND	PIV.[InfoField7]	IS	NOT NULL
WHERE	tn.[mapJobsID]	=	@intJobsID
AND		(
			tn.[InfoField7]			IS 	NULL 	OR
			UPPER(tn.[InfoField7]) 	= 	'NULL'
		)


UPDATE	tn
SET		[InfoField8]	=	PIV.[InfoField8]
FROM	BAFFInEmployees AS tn
		INNER JOIN PersonsCampus AS P			ON	P.[mapJobsID]		=	tn.[mapJobsID]
												AND	P.[SSN]				=	tn.[SSN]
		INNER JOIN PersonInfoValueCampus AS PIV	ON	PIV.[mapJobsID]		=	P.[mapJobsID]
												AND	PIV.[EmployersID]	=	P.[EmployersID]
												AND	PIV.[PersonsID]		=	P.[PersonsID]
												AND	PIV.[InfoField8]	IS	NOT NULL
WHERE	tn.[mapJobsID]	=	@intJobsID
AND		(
			tn.[InfoField8]			IS 	NULL 	OR
			UPPER(tn.[InfoField8]) 	= 	'NULL'
		)


IF @@ERROR != 0 
	BEGIN
		SET @intError = 3
		GOTO ERRORHANDLER
	END
																	

/******************************************************************
		Initialize "unchanged" fields with data from Campus
		PersonOrgDateValue
*******************************************************************/
UPDATE	tn
SET		[OrgDate1]	=	POD.[OrgDate1]
FROM	BAFFInEmployees AS tn
		INNER JOIN PersonsCampus AS P				ON	P.[mapJobsID]		=	tn.[mapJobsID]
													AND	P.[SSN]				=	tn.[SSN]
		INNER JOIN PersonOrgDateValueCampus AS POD	ON	POD.[mapJobsID]		=	P.[mapJobsID]
													AND	POD.[EmployersID]	=	P.[EmployersID]
													AND	POD.[PersonsID]		=	P.[PersonsID]
													AND	POD.[OrgDate1]		IS	NOT NULL
WHERE	tn.[mapJobsID]	=	@intJobsID
AND		tn.[OrgDate1]	= 	'01/01/1900'


UPDATE	tn
SET		[OrgDate2]	=	POD.[OrgDate2]
FROM	BAFFInEmployees AS tn
		INNER JOIN PersonsCampus AS P				ON	P.[mapJobsID]		=	tn.[mapJobsID]
													AND	P.[SSN]				=	tn.[SSN]
		INNER JOIN PersonOrgDateValueCampus AS POD	ON	POD.[mapJobsID]		=	P.[mapJobsID]
													AND	POD.[EmployersID]	=	P.[EmployersID]
													AND	POD.[PersonsID]		=	P.[PersonsID]
													AND	POD.[OrgDate2]		IS	NOT NULL
WHERE	tn.[mapJobsID]	=	@intJobsID
AND		tn.[OrgDate2]	= 	'01/01/1900'


UPDATE	tn
SET		[OrgDate3]	=	POD.[OrgDate3]
FROM	BAFFInEmployees AS tn
		INNER JOIN PersonsCampus AS P				ON	P.[mapJobsID]		=	tn.[mapJobsID]
													AND	P.[SSN]				=	tn.[SSN]
		INNER JOIN PersonOrgDateValueCampus AS POD	ON	POD.[mapJobsID]		=	P.[mapJobsID]
													AND	POD.[EmployersID]	=	P.[EmployersID]
													AND	POD.[PersonsID]		=	P.[PersonsID]
													AND	POD.[OrgDate3]		IS	NOT NULL
WHERE	tn.[mapJobsID]	=	@intJobsID
AND		tn.[OrgDate3]	= 	'01/01/1900'


UPDATE	tn
SET		[OrgDate4]	=	POD.[OrgDate4]
FROM	BAFFInEmployees AS tn
		INNER JOIN PersonsCampus AS P				ON	P.[mapJobsID]		=	tn.[mapJobsID]
													AND	P.[SSN]				=	tn.[SSN]
		INNER JOIN PersonOrgDateValueCampus AS POD	ON	POD.[mapJobsID]		=	P.[mapJobsID]
													AND	POD.[EmployersID]	=	P.[EmployersID]
													AND	POD.[PersonsID]		=	P.[PersonsID]
													AND	POD.[OrgDate4]		IS	NOT NULL
WHERE	tn.[mapJobsID]	=	@intJobsID
AND		tn.[OrgDate4]	= 	'01/01/1900'


UPDATE	tn
SET		[OrgDate5]	=	POD.[OrgDate5]
FROM	BAFFInEmployees AS tn
		INNER JOIN PersonsCampus AS P				ON	P.[mapJobsID]		=	tn.[mapJobsID]
													AND	P.[SSN]				=	tn.[SSN]
		INNER JOIN PersonOrgDateValueCampus AS POD	ON	POD.[mapJobsID]		=	P.[mapJobsID]
													AND	POD.[EmployersID]	=	P.[EmployersID]
													AND	POD.[PersonsID]		=	P.[PersonsID]
													AND	POD.[OrgDate5]		IS	NOT NULL
WHERE	tn.[mapJobsID]	=	@intJobsID
AND		tn.[OrgDate5]	= 	'01/01/1900'


IF @@ERROR != 0 
	BEGIN
		SET @intError = 4
		GOTO ERRORHANDLER
	END
																	

/******************************************************************
		Initialize "unchanged" fields with data from Campus
		PersonOrgValueCampus
*******************************************************************/
UPDATE	tn
SET		[OrgField1ID]	=	COrg.[EmployerKey]
FROM	BAFFInEmployees AS tn
		INNER JOIN PersonsCampus AS P				ON	P.[mapJobsID]		=	tn.[mapJobsID]
													AND	P.[SSN]				=	tn.[SSN]
		INNER JOIN PersonOrgValueCampus AS POrg		ON	POrg.[mapJobsID]	=	P.[mapJobsID]
													AND	POrg.[EmployersID]	=	P.[EmployersID]
													AND	POrg.[PersonsID]	=	P.[PersonsID]
													AND	POrg.[OrgField1ID]	IS	NOT NULL
		INNER JOIN camOrgFieldsValues31	AS cORG		ON	COrg.[OrgFieldID]	=	POrg.[OrgField1ID]								
WHERE	tn.[mapJobsID]		=	@intJobsID
AND		(
			tn.[OrgField1ID]			IS 	NULL 	OR
			UPPER(tn.[OrgField1ID]) 	= 	'NULL'
		)


UPDATE	tn
SET		[OrgField2ID]	=	COrg.[EmployerKey]
FROM	BAFFInEmployees AS tn
		INNER JOIN PersonsCampus AS P				ON	P.[mapJobsID]		=	tn.[mapJobsID]
													AND	P.[SSN]				=	tn.[SSN]
		INNER JOIN PersonOrgValueCampus AS POrg		ON	POrg.[mapJobsID]	=	P.[mapJobsID]
													AND	POrg.[EmployersID]	=	P.[EmployersID]
													AND	POrg.[PersonsID]	=	P.[PersonsID]
													AND	POrg.[OrgField2ID]	IS	NOT NULL
		INNER JOIN camOrgFieldsValues31	AS cORG		ON	COrg.[OrgFieldID]	=	POrg.[OrgField2ID]								
WHERE	tn.[mapJobsID]		=	@intJobsID
AND		(
			tn.[OrgField2ID]			IS 	NULL 	OR
			UPPER(tn.[OrgField2ID]) 	= 	'NULL'
		)


UPDATE	tn
SET		[OrgField3ID]	=	COrg.[EmployerKey]
FROM	BAFFInEmployees AS tn
		INNER JOIN PersonsCampus AS P				ON	P.[mapJobsID]		=	tn.[mapJobsID]
													AND	P.[SSN]				=	tn.[SSN]
		INNER JOIN PersonOrgValueCampus AS POrg		ON	POrg.[mapJobsID]	=	P.[mapJobsID]
													AND	POrg.[EmployersID]	=	P.[EmployersID]
													AND	POrg.[PersonsID]	=	P.[PersonsID]
													AND	POrg.[OrgField3ID]	IS	NOT NULL
		INNER JOIN camOrgFieldsValues31	AS cORG		ON	COrg.[OrgFieldID]	=	POrg.[OrgField3ID]								
WHERE	tn.[mapJobsID]		=	@intJobsID
AND		(
			tn.[OrgField3ID]			IS 	NULL 	OR
			UPPER(tn.[OrgField3ID]) 	= 	'NULL'
		)


UPDATE	tn
SET		[OrgField4ID]	=	COrg.[EmployerKey]
FROM	BAFFInEmployees AS tn
		INNER JOIN PersonsCampus AS P				ON	P.[mapJobsID]		=	tn.[mapJobsID]
													AND	P.[SSN]				=	tn.[SSN]
		INNER JOIN PersonOrgValueCampus AS POrg		ON	POrg.[mapJobsID]	=	P.[mapJobsID]
													AND	POrg.[EmployersID]	=	P.[EmployersID]
													AND	POrg.[PersonsID]	=	P.[PersonsID]
													AND	POrg.[OrgField4ID]	IS	NOT NULL
		INNER JOIN camOrgFieldsValues31	AS cORG		ON	COrg.[OrgFieldID]	=	POrg.[OrgField4ID]								
WHERE	tn.[mapJobsID]		=	@intJobsID
AND		(
			tn.[OrgField4ID]			IS 	NULL 	OR
			UPPER(tn.[OrgField4ID]) 	= 	'NULL'
		)


UPDATE	tn
SET		[OrgField5ID]	=	COrg.[EmployerKey]
FROM	BAFFInEmployees AS tn
		INNER JOIN PersonsCampus AS P				ON	P.[mapJobsID]		=	tn.[mapJobsID]
													AND	P.[SSN]				=	tn.[SSN]
		INNER JOIN PersonOrgValueCampus AS POrg		ON	POrg.[mapJobsID]	=	P.[mapJobsID]
													AND	POrg.[EmployersID]	=	P.[EmployersID]
													AND	POrg.[PersonsID]	=	P.[PersonsID]
													AND	POrg.[OrgField5ID]	IS	NOT NULL
		INNER JOIN camOrgFieldsValues31	AS cORG		ON	COrg.[OrgFieldID]	=	POrg.[OrgField5ID]								
WHERE	tn.[mapJobsID]		=	@intJobsID
AND		(
			tn.[OrgField5ID]			IS 	NULL 	OR
			UPPER(tn.[OrgField5ID]) 	= 	'NULL'
		)


UPDATE	tn
SET		[OrgField6ID]	=	COrg.[EmployerKey]
FROM	BAFFInEmployees AS tn
		INNER JOIN PersonsCampus AS P				ON	P.[mapJobsID]		=	tn.[mapJobsID]
													AND	P.[SSN]				=	tn.[SSN]
		INNER JOIN PersonOrgValueCampus AS POrg		ON	POrg.[mapJobsID]	=	P.[mapJobsID]
													AND	POrg.[EmployersID]	=	P.[EmployersID]
													AND	POrg.[PersonsID]	=	P.[PersonsID]
													AND	POrg.[OrgField6ID]	IS	NOT NULL
		INNER JOIN camOrgFieldsValues31	AS cORG		ON	COrg.[OrgFieldID]	=	POrg.[OrgField6ID]								
WHERE	tn.[mapJobsID]		=	@intJobsID
AND		(
			tn.[OrgField6ID]			IS 	NULL 	OR
			UPPER(tn.[OrgField6ID]) 	= 	'NULL'
		)


UPDATE	tn
SET		[OrgField7ID]	=	COrg.[EmployerKey]
FROM	BAFFInEmployees AS tn
		INNER JOIN PersonsCampus AS P				ON	P.[mapJobsID]		=	tn.[mapJobsID]
													AND	P.[SSN]				=	tn.[SSN]
		INNER JOIN PersonOrgValueCampus AS POrg		ON	POrg.[mapJobsID]	=	P.[mapJobsID]
													AND	POrg.[EmployersID]	=	P.[EmployersID]
													AND	POrg.[PersonsID]	=	P.[PersonsID]
													AND	POrg.[OrgField7ID]	IS	NOT NULL
		INNER JOIN camOrgFieldsValues31	AS cORG		ON	COrg.[OrgFieldID]	=	POrg.[OrgField7ID]								
WHERE	tn.[mapJobsID]		=	@intJobsID
AND		(
			tn.[OrgField7ID]			IS 	NULL 	OR
			UPPER(tn.[OrgField7ID]) 	= 	'NULL'
		)


UPDATE	tn
SET		[OrgField8ID]	=	COrg.[EmployerKey]
FROM	BAFFInEmployees AS tn
		INNER JOIN PersonsCampus AS P				ON	P.[mapJobsID]		=	tn.[mapJobsID]
													AND	P.[SSN]				=	tn.[SSN]
		INNER JOIN PersonOrgValueCampus AS POrg		ON	POrg.[mapJobsID]	=	P.[mapJobsID]
													AND	POrg.[EmployersID]	=	P.[EmployersID]
													AND	POrg.[PersonsID]	=	P.[PersonsID]
													AND	POrg.[OrgField8ID]	IS	NOT NULL
		INNER JOIN camOrgFieldsValues31	AS cORG		ON	COrg.[OrgFieldID]	=	POrg.[OrgField8ID]								
WHERE	tn.[mapJobsID]		=	@intJobsID
AND		(
			tn.[OrgField8ID]			IS 	NULL 	OR
			UPPER(tn.[OrgField8ID]) 	= 	'NULL'
		)


UPDATE	tn
SET		[OrgField9ID]	=	COrg.[EmployerKey]
FROM	BAFFInEmployees AS tn
		INNER JOIN PersonsCampus AS P				ON	P.[mapJobsID]		=	tn.[mapJobsID]
													AND	P.[SSN]				=	tn.[SSN]
		INNER JOIN PersonOrgValueCampus AS POrg		ON	POrg.[mapJobsID]	=	P.[mapJobsID]
													AND	POrg.[EmployersID]	=	P.[EmployersID]
													AND	POrg.[PersonsID]	=	P.[PersonsID]
													AND	POrg.[OrgField9ID]	IS	NOT NULL
		INNER JOIN camOrgFieldsValues31	AS cORG		ON	COrg.[OrgFieldID]	=	POrg.[OrgField9ID]								
WHERE	tn.[mapJobsID]		=	@intJobsID
AND		(
			tn.[OrgField9ID]			IS 	NULL 	OR
			UPPER(tn.[OrgField9ID]) 	= 	'NULL'
		)


IF @@ERROR != 0 
	BEGIN
		SET @intError = 5
		GOTO ERRORHANDLER
	END
																	

/******************************************************************
		Initialize "unchanged" fields with data from Campus
		PersonSalaryValueCampus
*******************************************************************/
UPDATE	tn
SET		[Salary1Value]	=	Sal.[Salary1Value]
FROM	BAFFInEmployees AS tn
		INNER JOIN PersonsCampus AS P				ON	P.[mapJobsID]		=	tn.[mapJobsID]
													AND	P.[SSN]				=	tn.[SSN]
		INNER JOIN PersonSalaryValueCampus AS Sal	ON	Sal.[mapJobsID]		=	P.[mapJobsID]
													AND	Sal.[EmployersID]	=	P.[EmployersID]
													AND	Sal.[PersonsID]		=	P.[PersonsID]
													AND	Sal.[Salary1Value]	IS	NOT NULL
WHERE	tn.[mapJobsID]		=		@intJobsID
AND		(
			tn.[Salary1Value]	IS 		NULL	OR
			UPPER(tn.[Salary1Value])	= 	'NULL'	OR
			tn.[Salary1Value]	LIKE	'9999%'
		)


UPDATE	tn
SET		[Salary2Value]	=	Sal.[Salary2Value]
FROM	BAFFInEmployees AS tn
		INNER JOIN PersonsCampus AS P				ON	P.[mapJobsID]		=	tn.[mapJobsID]
													AND	P.[SSN]				=	tn.[SSN]
		INNER JOIN PersonSalaryValueCampus AS Sal	ON	Sal.[mapJobsID]		=	P.[mapJobsID]
													AND	Sal.[EmployersID]	=	P.[EmployersID]
													AND	Sal.[PersonsID]		=	P.[PersonsID]
													AND	Sal.[Salary2Value]	IS	NOT NULL
WHERE	tn.[mapJobsID]		=		@intJobsID
AND		(
			tn.[Salary2Value]	IS 		NULL	OR
			UPPER(tn.[Salary2Value])	= 	'NULL'	OR
			tn.[Salary2Value]	LIKE	'9999%'
		)


UPDATE	tn
SET		[Salary3Value]	=	Sal.[Salary3Value]
FROM	BAFFInEmployees AS tn
		INNER JOIN PersonsCampus AS P				ON	P.[mapJobsID]		=	tn.[mapJobsID]
													AND	P.[SSN]				=	tn.[SSN]
		INNER JOIN PersonSalaryValueCampus AS Sal	ON	Sal.[mapJobsID]		=	P.[mapJobsID]
													AND	Sal.[EmployersID]	=	P.[EmployersID]
													AND	Sal.[PersonsID]		=	P.[PersonsID]
													AND	Sal.[Salary3Value]	IS	NOT NULL
WHERE	tn.[mapJobsID]		=		@intJobsID
AND		(
			tn.[Salary3Value]	IS 		NULL	OR
			UPPER(tn.[Salary3Value])	= 	'NULL'	OR
			tn.[Salary3Value]	LIKE	'9999%'
		)


UPDATE	tn
SET		[Salary4Value]	=	Sal.[Salary4Value]
FROM	BAFFInEmployees AS tn
		INNER JOIN PersonsCampus AS P				ON	P.[mapJobsID]		=	tn.[mapJobsID]
													AND	P.[SSN]				=	tn.[SSN]
		INNER JOIN PersonSalaryValueCampus AS Sal	ON	Sal.[mapJobsID]		=	P.[mapJobsID]
													AND	Sal.[EmployersID]	=	P.[EmployersID]
													AND	Sal.[PersonsID]		=	P.[PersonsID]
													AND	Sal.[Salary4Value]	IS	NOT NULL
WHERE	tn.[mapJobsID]		=		@intJobsID
AND		(
			tn.[Salary4Value]	IS 		NULL	OR
			UPPER(tn.[Salary4Value])	= 	'NULL'	OR
			tn.[Salary4Value]	LIKE	'9999%'
		)


UPDATE	tn
SET		[Salary5Value]	=	Sal.[Salary5Value]
FROM	BAFFInEmployees AS tn
		INNER JOIN PersonsCampus AS P				ON	P.[mapJobsID]		=	tn.[mapJobsID]
													AND	P.[SSN]				=	tn.[SSN]
		INNER JOIN PersonSalaryValueCampus AS Sal	ON	Sal.[mapJobsID]		=	P.[mapJobsID]
													AND	Sal.[EmployersID]	=	P.[EmployersID]
													AND	Sal.[PersonsID]		=	P.[PersonsID]
													AND	Sal.[Salary5Value]	IS	NOT NULL
WHERE	tn.[mapJobsID]		=		@intJobsID
AND		(
			tn.[Salary5Value]	IS 		NULL	OR
			UPPER(tn.[Salary5Value])	= 	'NULL'	OR
			tn.[Salary5Value]	LIKE	'9999%'
		)


UPDATE	tn
SET		[Salary6Value]	=	Sal.[Salary6Value]
FROM	BAFFInEmployees AS tn
		INNER JOIN PersonsCampus AS P				ON	P.[mapJobsID]		=	tn.[mapJobsID]
													AND	P.[SSN]				=	tn.[SSN]
		INNER JOIN PersonSalaryValueCampus AS Sal	ON	Sal.[mapJobsID]		=	P.[mapJobsID]
													AND	Sal.[EmployersID]	=	P.[EmployersID]
													AND	Sal.[PersonsID]		=	P.[PersonsID]
													AND	Sal.[Salary6Value]	IS	NOT NULL
WHERE	tn.[mapJobsID]		=		@intJobsID
AND		(
			tn.[Salary6Value]	IS 		NULL	OR
			UPPER(tn.[Salary6Value])	= 	'NULL'	OR
			tn.[Salary6Value]	LIKE	'9999%'
		)


UPDATE	tn
SET		[Salary7Value]	=	Sal.[Salary7Value]
FROM	BAFFInEmployees AS tn
		INNER JOIN PersonsCampus AS P				ON	P.[mapJobsID]		=	tn.[mapJobsID]
													AND	P.[SSN]				=	tn.[SSN]
		INNER JOIN PersonSalaryValueCampus AS Sal	ON	Sal.[mapJobsID]		=	P.[mapJobsID]
													AND	Sal.[EmployersID]	=	P.[EmployersID]
													AND	Sal.[PersonsID]		=	P.[PersonsID]
													AND	Sal.[Salary7Value]	IS	NOT NULL
WHERE	tn.[mapJobsID]		=		@intJobsID
AND		(
			tn.[Salary7Value]	IS 		NULL	OR
			UPPER(tn.[Salary7Value])	= 	'NULL'	OR
			tn.[Salary7Value]	LIKE	'9999%'
		)


IF @@ERROR != 0 
	BEGIN
		SET @intError = 6
		GOTO ERRORHANDLER
	END
																	

RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error! There was a problem extracting 	Persons 			data from Campus.'
			WHEN 2 THEN 'Error! There was a problem intialize 	Persons 			data.'
			WHEN 3 THEN 'Error! There was a problem intialize 	PersonInfoValue 	data.'
			WHEN 4 THEN 'Error! There was a problem intialize 	PersonOrgDateValue 	data.'
			WHEN 5 THEN 'Error! There was a problem intialize 	PersonOrgValue 		data.'
			WHEN 6 THEN 'Error! There was a problem intialize 	PersonSalaryValue 	data.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
