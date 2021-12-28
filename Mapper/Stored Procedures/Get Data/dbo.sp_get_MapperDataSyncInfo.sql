SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_get_MapperDataSyncInfo    Script Date: 02/17/2006 10:25:41 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_get_MapperDataSyncInfo]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_get_MapperDataSyncInfo]
GO

CREATE PROCEDURE [dbo].[sp_get_MapperDataSyncInfo]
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
		IF @vcTN = 'Persons50'
			BEGIN
				SET	@vcSQL = 
					'
					SELECT	TOP 5000 
							tn.*, 
							CE.[CensusLoadUserFlag], 
							E.[InitialUserName],
							E.[InitialPassword]
					FROM	' + @vcTN + ' AS tn
							INNER JOIN camEmployers AS CE	ON 	CE.[EmployerKey] 	= 	' + CAST(@iEmpID AS varchar) + '
							LEFT JOIN BAFFInEmployees AS E	ON 	E.[mapJobsID]		=	tn.[mapJobsID]
															AND	E.[SSN] 			= 	tn.[SSN]
					WHERE	tn.[mapJobsID] = ' + CAST(@iJobID AS varchar) + '
					AND		(
								tn.[ChangeFlag] IS NULL OR 
								ISNULL(tn.[ChangeFlag], '''') IN (''R'', ''S'')
							)
					ORDER BY	
							tn.[SSN]
					'
			END


		IF (	@vcTN = 'PersonAdditionalInfo50' 		OR
				@vcTN = 'PersonCOBCoverage50' 			OR
				@vcTN = 'PersonInfoValue50' 			OR
				@vcTN = 'PersonOrgDateValue50' 			OR
				@vcTN = 'PersonOrgValue50' 				OR
				@vcTN = 'PersonSalaryIllustration50' 	OR
				@vcTN = 'PersonSalaryValue50' 			OR
				@vcTN = 'NextYearSalaries50' 			OR
				@vcTN = 'AppPersonCoverage50' 			OR
				@vcTN = 'PendingPersCoverage50' 		OR
				@vcTN = 'PersonsLevelCoverage50' 		OR
				@vcTN = 'Dependents50' 
			)
			BEGIN
				SET	@vcSQL = 
					'
					SELECT	tn.*
					FROM	' + @vcTN + ' AS tn
							INNER JOIN Persons50 AS P	ON 	P.[mapJobsID] 	= 	tn.[mapJobsID]
														AND	P.[PersonsID]	=	tn.[PersonsID]
														AND	UPPER(ISNULL(P.[ChangeFlag], ''''))	!=	''E''
					WHERE	tn.[mapJobsID] = ' + CAST(@iJobID AS varchar) + '
					AND		tn.[CampusPersonsID] IS NOT NULL
					AND		(
								tn.[ChangeFlag] IS NULL OR 
								ISNULL(tn.[ChangeFlag], '''') IN (''R'', ''S'')
							)
					ORDER BY	
							tn.[PersonsID]
					'
			END


		IF (	@vcTN = 'DependentsAdditionalInfo50' 	OR 
				@vcTN = 'AppDependentCoverage50' 		OR
				@vcTN = 'DependentCOBCoverage50' 		
			)
			BEGIN
				SET	@vcSQL = 
					'
					SELECT	tn.*
					FROM	' + @vcTN + ' AS tn
							INNER JOIN Dependents50 AS D	ON 	D.[mapJobsID] 		= 	tn.[mapJobsID]
															AND	D.[DependentsID]	=	tn.[DependentsID]
															AND	UPPER(ISNULL(D.[ChangeFlag], ''''))	!=	''E''
					WHERE	tn.[mapJobsID] = ' + CAST(@iJobID AS varchar) + '
					AND		tn.[CampusDependentsID] IS NOT NULL
					AND		(
								tn.[ChangeFlag] IS NULL OR 
								ISNULL(tn.[ChangeFlag], '''') IN (''R'', ''S'')
							)
					ORDER BY	
							tn.[DependentsID]
					'
			END


		IF @vcTN = 'BeneficiaryCoveragePercents50' 
			BEGIN
				SET	@vcSQL = 
					'
					SELECT	tn.*
					FROM	' + @vcTN + ' AS tn
							INNER JOIN Dependents50 AS D	ON 	D.[mapJobsID] 		= 	tn.[mapJobsID]
															AND	D.[DependentsID]	=	tn.[DependentsID]
															AND	UPPER(ISNULL(D.[ChangeFlag], ''''))	!=	''E''
							INNER JOIN Persons50 AS P		ON 	P.[mapJobsID] 		= 	tn.[mapJobsID]
															AND	P.[PersonsID]		=	tn.[PersonsID]
															AND	UPPER(ISNULL(P.[ChangeFlag], ''''))	!=	''E''
					WHERE	tn.[mapJobsID] = ' + CAST(@iJobID AS varchar) + '
					AND		tn.[CampusPersonsID] IS NOT NULL
					AND		tn.[CampusDependentsID] IS NOT NULL
					AND		(
								tn.[ChangeFlag] IS NULL OR 
								ISNULL(tn.[ChangeFlag], '''') IN (''R'', ''S'')
							)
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

