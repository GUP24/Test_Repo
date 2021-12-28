CREATE PROCEDURE [STAGE].map_FC_Get_Euro_Active_Employee
								(
								@intEmployersID 	as int, 
								@varLocationCode	as varchar(255) = '(''CIRCLE'', ''DEVON'', ''MIDDLEBERG'', ''MVBMS'')'
								)


AS


/******************************************************************
Purpose :	This Proc will 

Inputs  :   EmployersID
		
Returns :   None

Authors	:	Thuy Bui				02/26/2004	Created

History:	

Notes:		

Sample:

DECLARE		@intEmployersID	int
DECLARE		@varLocationCode	int

exec 	map_FC_Get_Euro_Active_Employee	@intEmployersID, @varLocationCode
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)
DECLARE @sdtLastDay 		smalldatetime
DECLARE @sdtToday 		smalldatetime

DECLARE	@varEmployersID	varchar(30)

SET NOCOUNT ON

SET	@varEmployersID = CAST(@intEmployersID as varchar)

SELECT @sdtLastDay = DATEADD(D, -1, CAST(CAST(MONTH(DATEADD(M, 1, @sdtToday)) AS VARCHAR) + '/1/' + CAST(YEAR(@sdtToday) AS VARCHAR) AS smalldatetime))


/* Print 5 Blank Lines - we will do since FileCreator will print a Header also */
SELECT	TOP 2 ''
FROM	sysobjects --using sysobjects here since the name will not change and there will be more than 4 records here


/** Check to see if we are dealing with a specific location / or all locations **/
IF	@varLocationCode IS NULL
	BEGIN
		/*******************************
			ALL Locations 
		********************************/	
		SELECT	EL.[Name] AS 'Location Name', COUNT(EL.[Name]) AS 'Total'
		FROM	Persons AS P
				INNER JOIN Employers 			AS E 	ON E.[EmployersID] 			= P.[EmployersID]
				INNER JOIN EmployersLocation 	AS EL 	ON EL.[EmployersLocationID] = P.[EmployersLocationID]
		WHERE	E.[EmployerKey] = '45'
		AND		P.[EepersonstatusID] = 14
		AND		P.[Hiredate] <= @sdtLastDay
		GROUP BY
				EL.[Name]
		ORDER BY
				EL.[Name]
	END
ELSE
	BEGIN
		/*******************************
			Specified Locations 
		********************************/	
		SELECT	EL.[Name] AS 'Location Name', COUNT(EL.[Name]) AS 'Total'
		FROM	Persons AS P
				INNER JOIN Employers 			AS E 	ON E.[EmployersID] 			= P.[EmployersID]
				INNER JOIN EmployersLocation 	AS EL 	ON EL.[EmployersLocationID] = P.[EmployersLocationID]
		WHERE	E.[EmployerKey] = '45'
		AND		P.[EepersonstatusID] = 14
		AND		P.[Hiredate] <= @sdtLastDay
		AND		UPPER(EL.[Name]) IN ('CIRCLE', 'DEVON', 'MIDDLEBERG', 'MVBMS')
		GROUP BY
				EL.[Name]
		ORDER BY
				EL.[Name]
	END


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
			WHEN 1 THEN 'Error There was a Problem Truncating the BAFF Tables'
			WHEN 2 THEN 'Error There was a Problem Deleting the specified Employer in the BAFF Tables'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
