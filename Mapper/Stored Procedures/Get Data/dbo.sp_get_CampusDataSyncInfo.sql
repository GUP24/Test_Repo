SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_get_CampusDataSyncInfo    Script Date: 02/17/2006 10:25:41 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_get_CampusDataSyncInfo]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_get_CampusDataSyncInfo]
GO

CREATE PROCEDURE [dbo].[sp_get_CampusDataSyncInfo]
	@iEmpID		int,
	@iJobID		int,
	@vcTN		varchar(255),
	@iPrintOnly	int	=	0

/******************************************************************
Purpose :   This stored procedure will return all rows and columns from Mapper Persons table

Inputs  :	@iEmpID		Employer ID
			@iJobID		Job ID
			@vcTN		Table Name

Returns :   Data Set

Authors :	Thuy Bui	Created		02/17/2006

Notes	:	ChangeFlag Values
				F	==	Flex Credit
				I	==	Inserted
				P	==	Processed
				R	==	Rehired
				S	==	Campus ID value(s) has/have been synchronized w/ Campus' value(s)
				U	==	Updated
*******************************************************************/

AS

SET NOCOUNT ON

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE @vcSQL					varchar(8000)

/*
DECLARE @iEmpID		int,
		@iJobID		int,
		@vcTN		varchar(255),
		@iPrintOnly	int	=	0

SELECT	@iEmpID		=	xxx,
		@iJobID		=	xxx,
		@vcTN		=	'TableName',
		@iPrintOnly	=	1
*/

IF LEN(LTRIM(RTRIM(@vcTN))) = 0
	BEGIN
		SET		@intError = 1
		GOTO 	ERRORHANDLER
	END
ELSE
	BEGIN
		IF @vcTN = 'Persons'
			BEGIN
				SET	@vcSQL = 
					'
					SELECT	tn.*
					FROM	' + @vcTN + 'Campus AS tn
							INNER JOIN camEmployersLocation AS EL	ON	EL.[EmployersID]			=	tn.[EmployersID]
																	AND	EL.[EmployersLocationID]	=	tn.[EmployersLocationID]
																	AND	EL.[LocationFlag]			=	0
							INNER JOIN Persons50 AS PM				ON	PM.[mapJobsID]				=	tn.[mapJobsID]
																	AND	PM.[EmployersID]			=	tn.[EmployersID]
																	AND	UPPER(ISNULL(PM.[ChangeFlag], ''''))	!=	''E''
																	AND ISNULL(PM.[CampusPersonsID], 0) = tn.[PersonsID]
					WHERE	tn.[mapJobsID] = ' + CAST(@iJobID AS varchar) + '
					ORDER BY	
							tn.[SSN]
					'
			END


		IF (	@vcTN = 'PersonAdditionalInfo' 		OR
				@vcTN = 'PersonCOBCoverage' 		OR
				@vcTN = 'PersonInfoValue' 			OR
				@vcTN = 'PersonOrgDateValue' 		OR
				@vcTN = 'PersonOrgValue' 			OR
				@vcTN = 'PersonSalaryIllustration' 	OR
				@vcTN = 'PersonSalaryValue' 		OR
				@vcTN = 'NextYearSalaries' 			OR
				@vcTN = 'PendingPersCoverage' 		OR
				@vcTN = 'Dependents' 
			)
			BEGIN
				SET	@vcSQL = 
					'
					SELECT	tn.*
					FROM	' + @vcTN + 'Campus AS tn
							INNER JOIN PersonsCampus AS P			ON 	P.[mapJobsID] 				= 	tn.[mapJobsID]
																	AND	P.[EmployersID]				=	tn.[EmployersID]
																	AND	P.[PersonsID]				=	tn.[PersonsID]
							INNER JOIN camEmployersLocation AS EL	ON	EL.[EmployersID]			=	P.[EmployersID]
																	AND	EL.[EmployersLocationID]	=	P.[EmployersLocationID]
																	AND	EL.[LocationFlag]			=	0
							INNER JOIN Persons50 AS PM				ON	PM.[mapJobsID]				=	P.[mapJobsID]
																	AND	PM.[EmployersID]			=	P.[EmployersID]
																	AND	UPPER(ISNULL(PM.[ChangeFlag], ''''))	!=	''E''
																	AND PM.[CampusPersonsID]		IS	NOT NULL
																	AND PM.[CampusPersonsID]		= 	P.[PersonsID]
					WHERE	tn.[mapJobsID] = ' + CAST(@iJobID AS varchar) + '
					ORDER BY	
							tn.[PersonsID]
					'
			END


		IF (	@vcTN = 'DependentsAdditionalInfo' 	OR 
				@vcTN = 'DependentCOBCoverage' 		
			)
			BEGIN
				SET	@vcSQL = 
					'
					SELECT	tn.*
					FROM	' + @vcTN + 'Campus AS tn
							INNER JOIN DependentsCampus AS D		ON 	D.[mapJobsID] 				= 	tn.[mapJobsID]
																	AND	D.[EmployersID]				=	tn.[EmployersID]
																	AND	D.[DependentsID]			=	tn.[DependentsID]
							INNER JOIN PersonsCampus AS P			ON 	P.[mapJobsID] 				= 	D.[mapJobsID]
																	AND	P.[PersonsID]				=	D.[PersonsID]
																	AND	P.[EmployersID]				=	D.[EmployersID]
							INNER JOIN camEmployersLocation AS EL	ON	EL.[EmployersID]			=	P.[EmployersID]
																	AND	EL.[EmployersLocationID]	=	P.[EmployersLocationID]
																	AND	EL.[LocationFlag]			=	0
							INNER JOIN Persons50 AS PM				ON	PM.[mapJobsID]				=	P.[mapJobsID]
																	AND	PM.[EmployersID]			=	P.[EmployersID]
																	AND	UPPER(ISNULL(PM.[ChangeFlag], ''''))	!=	''E''
																	AND PM.[CampusPersonsID]		IS	NOT NULL
																	AND PM.[CampusPersonsID]		= 	P.[PersonsID]
					WHERE	tn.[mapJobsID] = ' + CAST(@iJobID AS varchar) + '
					ORDER BY	
							tn.[DependentsID]
					'
			END


		IF @vcTN = 'BeneficiaryCoveragePercents' 
			BEGIN
				SET	@vcSQL = 
					'
					SELECT	tn.*
					FROM	' + @vcTN + 'Campus AS tn
							INNER JOIN DependentsCampus AS D		ON 	D.[mapJobsID] 				= 	tn.[mapJobsID]
																	AND	D.[EmployersID]				=	tn.[EmployersID]
																	AND	D.[DependentsID]			=	tn.[DependentsID]
							INNER JOIN PersonsCampus AS P			ON 	P.[mapJobsID] 				= 	D.[mapJobsID]
																	AND	P.[PersonsID]				=	D.[PersonsID]
																	AND	P.[EmployersID]				=	D.[EmployersID]
							INNER JOIN camEmployersLocation AS EL	ON	EL.[EmployersID]			=	P.[EmployersID]
																	AND	EL.[EmployersLocationID]	=	P.[EmployersLocationID]
																	AND	EL.[LocationFlag]			=	0
							INNER JOIN Persons50 AS PM				ON	PM.[mapJobsID]				=	P.[mapJobsID]
																	AND	PM.[EmployersID]			=	P.[EmployersID]
																	AND	UPPER(ISNULL(PM.[ChangeFlag], ''''))	!=	''E''
																	AND PM.[CampusPersonsID]		IS	NOT NULL
																	AND PM.[CampusPersonsID]		= 	P.[PersonsID]
					WHERE	tn.[mapJobsID] = ' + CAST(@iJobID AS varchar) + '
					ORDER BY	
							tn.[DependentsID]
					'
			END


		IF (	@vcTN = 'AppPersonCoverage' 	OR 
				@vcTN = 'AppDependentCoverage' 		
			)
			BEGIN
				SET	@vcSQL = 
					'
					SELECT	tn.*
					FROM	' + SUBSTRING(@vcTN, 4, LEN(@vcTN) - 3) + 'Campus AS tn
							INNER JOIN DependentsCampus AS D		ON 	D.[mapJobsID] 				= 	tn.[mapJobsID]
																	AND	D.[EmployersID]				=	tn.[EmployersID]
																	AND	D.[DependentsID]			=	tn.[DependentsID]
							INNER JOIN PersonsCampus AS P			ON 	P.[mapJobsID] 				= 	D.[mapJobsID]
																	AND	P.[PersonsID]				=	D.[PersonsID]
																	AND	P.[EmployersID]				=	D.[EmployersID]
							INNER JOIN camEmployersLocation AS EL	ON	EL.[EmployersID]			=	P.[EmployersID]
																	AND	EL.[EmployersLocationID]	=	P.[EmployersLocationID]
																	AND	EL.[LocationFlag]			=	0
							INNER JOIN Persons50 AS PM				ON	PM.[mapJobsID]				=	P.[mapJobsID]
																	AND	PM.[EmployersID]			=	P.[EmployersID]
																	AND	UPPER(ISNULL(PM.[ChangeFlag], '''')	!=	''E''
																	AND PM.[CampusPersonsID]		IS	NOT NULL
																	AND PM.[CampusPersonsID]		= 	P.[PersonsID]
					WHERE	tn.[mapJobsID] = ' + CAST(@iJobID AS varchar) + '
					ORDER BY	
							tn.[DependentsID]
					'
			END
	END


IF @iPrintOnly = 1
	PRINT @vcSQL
ELSE
	EXEC(@vcSQL)

	
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 1
		GOTO 	ERRORHANDLER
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
			WHEN 1 THEN 'Error There was a Problem Executing this statement: ' + @vcSQL
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

GO


SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

