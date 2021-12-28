   
if exists (select * from sysobjects where id = object_id(N'[dbo].[map_FC_Get_Euro_Active_Employee]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[map_FC_Get_Euro_Active_Employee]
GO



CREATE PROCEDURE [dbo].[map_FC_Get_Euro_Active_Employee]
								(
								@intEmployersID		as int,
								@varLocationCode	as varchar(255) = '(''CIRCLE'', ''DEVON'', ''MIDDLEBERG'', ''MVBMS'')'
								)


AS


/******************************************************************
Purpose :	This query shall get the total count of all active Euro RSCG MVBMS employees 
			in the following employer locations: 3CY (Middleberg), 3DA (Circle), 3DB (Devon) 
			and K59 (MVBMS).  
			
			Do not include employees from 3CX (ASL), 3CZ (Meridian) or Magnet (TBD) in the total count.

Inputs  :   EmployersID
		
Returns :   None

Authors	:	Thuy Bui				02/26/2004	Created

History:	Thuy Bui				12/15/2004	Correct last day logic

			Thuy Bui				01/20/2005	Inclusion and Exclusion Criteria
												This query shall get the total count of all active Euro RSCG WORLDWIDE 
												employees in the except for location id 6 (NRS).  Please list the 
												OrgField5ID Description and then the count of employees in that office 
												location.

			Thuy Bui				04/15/2005	Employers.EmployerKey is a varchar field. We need to put quote around it.
												Otherwise it will be cast to int and cause error when data is not an int.
Notes:		

Sample:

DECLARE		@intEmployersID	int

exec 	[dbo].[map_FC_Get_Euro_Active_Employee]	@intEmployersID
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)
DECLARE @sdtLastDay 	smalldatetime
DECLARE @sdtToday 		smalldatetime

DECLARE	@varEmployersID	varchar(30)
DECLARE	@varSQL			varchar(4000)

/*
DECLARE	@intEmployersID 	as int, 
		@varLocationCode	as varchar(255) 
	
SELECT	@intEmployersID 	= 45, 
		@varLocationCode	= '(''3CY'', ''3DA'', ''3DB'', ''K59'')'
*/

SET NOCOUNT ON

SET	@varEmployersID = CAST(@intEmployersID as varchar)
SET	@sdtToday = dateadd(m, -1, GETDATE())

-- SELECT @sdtLastDay = DATEADD(D, -1, CAST(CAST(MONTH(DATEADD(M, 1, @sdtToday)) AS VARCHAR) + '/1/' + CAST(YEAR(@sdtToday) AS VARCHAR) AS smalldatetime))
SELECT @sdtLastDay = dbo.LastMonthDay( @sdtToday )


/* Print 5 Blank Lines - we will do since FileCreator will print a Header also */
SELECT	TOP 2 ''
FROM	sysobjects --using sysobjects here since the name will not change and there will be more than 4 records here


/** Check to see if we are dealing with a specific location / or all locations **/
IF	@varLocationCode IS NULL
	BEGIN
		/*******************************
			ALL Locations 
		********************************/	
		SET @varSQL = 
			'
			SELECT	Org.[EmployerKey] 			AS 	[Location Name], 
					COUNT(Org.[EmployerKey]) 	AS 	[Total]
			FROM	Persons AS P
					INNER JOIN Employers 		AS E 	ON 	E.[EmployersID] 	= 	P.[EmployersID]
					LEFT JOIN PersonOrgValue	AS POrg	ON	POrg.[EmployersID] 	= 	P.[EmployersID]
														AND	POrg.[PersonsID] 	= 	P.[PersonsID]
					INNER JOIN OrgFieldsValues	AS Org	ON	Org.[EmployersID] 	= 	POrg.[EmployersID]
														AND	Org.[OrgFieldID] 	= 	POrg.[OrgField5ID]
			WHERE	E.[EmployerKey] 		= 	''' + @varEmployersID + '''
			AND		P.[eePersonStatusID] 	= 	14
			AND		P.[Hiredate] 			<= 	''' + CONVERT(varchar, @sdtLastDay, 101) + '''
			GROUP BY
					Org.[EmployerKey]
			ORDER BY
					Org.[EmployerKey]
			'
	END
ELSE
	BEGIN
		/*******************************
			Specified Locations 
		********************************/	
		SET @varSQL = 
			'
			SELECT	Org.[EmployerKey] 			AS 	[Location Name], 
					COUNT(Org.[EmployerKey]) 	AS 	[Total]
			FROM	Persons AS P
					INNER JOIN Employers 			AS E 	ON E.[EmployersID] 			= P.[EmployersID]
					LEFT JOIN PersonOrgValue	AS POrg	ON	POrg.[EmployersID] 	= 	P.[EmployersID]
														AND	POrg.[PersonsID] 	= 	P.[PersonsID]
					INNER JOIN OrgFieldsValues	AS Org	ON	Org.[EmployersID] 	= 	POrg.[EmployersID]
														AND	Org.[OrgFieldID] 	= 	POrg.[OrgField5ID]
			WHERE	E.[EmployerKey] 		= 	''' + @varEmployersID + '''
			AND		P.[eePersonStatusID] 	= 	14
			AND		P.[Hiredate] 			<= 	''' + CONVERT(varchar, @sdtLastDay, 101) + ''' 
			AND		UPPER( Org.[EmployerKey] ) 	IN 	' + @varLocationCode + '
			GROUP BY
					Org.[EmployerKey]
			ORDER BY
					Org.[EmployerKey]
			'
	END


SET @varSQL = 
	'
	SELECT	Org.[EmployerKey] 			AS 	[Location Name], 
			COUNT(Org.[EmployerKey]) 	AS 	[Total]
	FROM	Persons AS P
			INNER JOIN Employers 		AS E 	ON 	E.[EmployersID] 	= 	P.[EmployersID]
			LEFT JOIN PersonOrgValue	AS POrg	ON	POrg.[EmployersID] 	= 	P.[EmployersID]
												AND	POrg.[PersonsID] 	= 	P.[PersonsID]
			INNER JOIN OrgFieldsValues	AS Org	ON	Org.[EmployersID] 	= 	POrg.[EmployersID]
												AND	Org.[OrgFieldID] 	= 	POrg.[OrgField5ID]
	WHERE	E.[EmployerKey] 		= 	''' + @varEmployersID + '''
	AND		P.[eePersonStatusID] 	= 	14
	AND		P.[Hiredate] 			<= 	''' + CONVERT(varchar, @sdtLastDay, 101) + '''
	AND		Org.[EmployerKey]		!=	''6NRS''
	GROUP BY
			Org.[EmployerKey]
	ORDER BY
			Org.[EmployerKey]
	'

-- PRINT @varSQL
EXEC(@varSQL)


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
			WHEN 1 THEN 'Error There was a Problem gettting employee count in map_FC_Get_Euro_Active_Employee'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

GO

