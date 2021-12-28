if exists (select * from sysobjects where id = object_id(N'[dbo].[map_GetOptionsLevelsForEmployer]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[map_GetOptionsLevelsForEmployer]
GO

SET QUOTED_IDENTIFIER  ON    SET ANSI_NULLS  ON 
GO



CREATE procedure dbo.map_GetOptionsLevelsForEmployer
				(
				@intEmployersID int,
				@intNextYear	int = 0
				)

/*******************************************************************************************
	PURPOSE:	This will return the BAFF Codes for an Employer

	INPUT:		@intmapJobsID		map Job ID
								
	OUTPUT:		Error code

	AUTHORS:	Christopher Richards	
				
********************************************************************************************/

AS

SET NOCOUNT ON

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)


/*******************************************************************************
Get the Product BAFF codes
*******************************************************************************/
IF	@intNextYear = 0
	BEGIN

	SELECT 	OL.* 
	INTO	#tmpCurOptions
	FROM 	OptionsLevels OL
			INNER JOIN OptionsLevelsText OLT ON OL.OptionsID = OLT.OptionsID
											AND OL.LevelFlag = OLT.LevelFlag
	WHERE 	OL.EmployersID = @intEmployersID 
	AND		ISNUMERIC(OL.EmployerKey) = 1
	AND		OL.EmployerKey IS NOT NULL
	ORDER BY 
			OL.LevelFlag ASC, CAST(OL.EmployerKey as int)
			
			
	INSERT INTO
			#tmpCurOptions
	SELECT 	OL.* 
	FROM 	OptionsLevels OL
			INNER JOIN OptionsLevelsText OLT ON OL.OptionsID = OLT.OptionsID
											AND OL.LevelFlag = OLT.LevelFlag
	WHERE 	OL.EmployersID = @intEmployersID 
	AND		(
				ISNUMERIC(OL.EmployerKey) = 0
			OR	OL.EmployerKey IS NULL
			)
	ORDER BY 
			OL.LevelFlag ASC, OL.EmployerKey

	SELECT	*
	FROM	#tmpCurOptions

	DROP TABLE #tmpCurOptions

	END
ELSE
	BEGIN
	
	SELECT 	OL.* 
	INTO	#tmpNYOptions
	FROM 	NextYearOptionsLevels OL
			INNER JOIN NextYearOptionsLevelsText OLT ON OL.OptionsID = OLT.OptionsID
											AND OL.LevelFlag = OLT.LevelFlag
	WHERE 	OL.EmployersID = @intEmployersID 
	AND		ISNUMERIC(OL.EmployerKey) = 1
	AND		OL.EmployerKey IS NOT NULL
	ORDER BY 
			OL.LevelFlag ASC, CAST(OL.EmployerKey as int)
			
			
	INSERT INTO
			#tmpNYOptions
	SELECT 	OL.* 
	FROM 	NextYearOptionsLevels OL
			INNER JOIN NextYearOptionsLevelsText OLT ON OL.OptionsID = OLT.OptionsID
											AND OL.LevelFlag = OLT.LevelFlag
	WHERE 	OL.EmployersID = @intEmployersID 
	AND		(
				ISNUMERIC(OL.EmployerKey) = 0
			OR	OL.EmployerKey IS NULL
			)
	ORDER BY 
			OL.LevelFlag ASC, OL.EmployerKey

	SELECT	*
	FROM	#tmpNYOptions

	DROP TABLE #tmpNYOptions


	END
	



IF @@ERROR != 0 
	BEGIN
	SET @intError = 1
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
			WHEN 1 THEN 'General Error'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

GO

GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

GO
GRANT EXECUTE ON [dbo].[map_GetOptionsLevelsForEmployer] TO eeMapper
GO
