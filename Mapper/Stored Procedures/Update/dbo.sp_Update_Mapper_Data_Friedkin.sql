CREATE PROCEDURE stage.sp_Update_Mapper_Data_Friedkin
								(
								@intEmployersID 	as int, 
								@intJobsID 			as int
								)

AS


/******************************************************************
Purpose :	This Proc will perform customized Demo load logic per the ISD

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Jason Carden		Created		11/10/2005
			Gopala				Modified	09/06/2006	BAEDI TD# 1598
														Added logic to adjust salary values when classid changes from 1, 2 to 50 and vice versa
														Added logic to update NY Sal1
			Gopala				Modified	11/09/2006  BAEDI TD# 1794
														Added logic to update NY campus tables for class change and rehires
						

History:	

Notes:		

Sample:

exec 	sp_Update_Mapper_Data_Friedkin 80, 776
*******************************************************************/

SET NOCOUNT ON

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)
DECLARE @intmapErrorCodesID		int
DECLARE @cErrorTypeDflt			char(1)
DECLARE @iInternalReviewDflt	int
DECLARE @iExternalReviewDflt	int


/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET @intEmployersID 		= 80
	SET @intJobsID 				= 776
*/


/******************************************************************
		Per TD #196, if the PersonStatus in Campus is Death, 
		don't update eePersonStatusID and DeathDate from 
		the interface.	
*******************************************************************/
UPDATE	P
SET		[eePersonStatusID] = CP.[eePersonStatusID],
		[DeathDate] = CP.[DeathDate]
FROM	Persons50 AS P
		INNER JOIN PersonsCampus AS CP	ON 	CP.[mapJobsID] 		= 	P.[mapJobsID]
										AND	CP.[EmployersID] 	= 	P.[EmployersID]
										AND	CP.[PersonsID] 		= 	ISNULL(P.[CampusPersonsID], 0)
WHERE	P.[mapJobsID] = @intJobsID
AND		(
			CP.[eePersonStatusID] 	!= 	P.[eePersonStatusID]	OR 
			CP.[DeathDate] 			!= 	P.[DeathDate]
		)
AND		CP.eePersonStatusID = 2  -- Death


IF @@ERROR != 0 
	BEGIN
		SET @intError = 6

		GOTO ERRORHANDLER
	END



/******************************************************************
		Do not update Salary1Value, Salary7Value 
		(replace with campus values)
*******************************************************************/
UPDATE	PSV
SET		PSV.[Salary1Value] = PSVC.[Salary1Value],
		PSV.[Salary7Value] = PSVC.[Salary7Value]
FROM	PersonSalaryValue50 PSV
		INNER JOIN PersonsCampus AS CP	ON 	CP.[mapJobsID] 		= 	PSV.[mapJobsID]
			AND	CP.[mapEmployersID] 	= 	PSV.[mapEmployersID]
			AND	CP.[PersonsID] 		= 	PSV.[CampusPersonsID]
		INNER JOIN PersonSalaryValueCampus PSVC ON CP.[mapJobsID] 		= 	PSVC.[mapJobsID]
			AND	CP.[mapEmployersID] 	= 	PSVC.[mapEmployersID]
			AND	CP.[PersonsID] 		= 	PSVC.[PersonsID]
WHERE	PSV.[mapJobsID] = @intJobsID

IF @@ERROR != 0 
	BEGIN
		SET @intError = 8

		GOTO ERRORHANDLER
	END

/******************************************************************
		Per TD #1598, if the Person is a New Hire, Update Salary1 
		in H01 file to Salary1 and Salary 7 in campus
*******************************************************************/

UPDATE	PSV
SET		PSV.[Salary7Value] = PSV.[Salary1Value]
FROM	PersonSalaryValue50 PSV
		LEFT JOIN PersonsCampus AS CP	ON 	CP.[mapJobsID] 		= 	PSV.[mapJobsID]
			AND	CP.[mapEmployersID] 	= 	PSV.[mapEmployersID]
			AND	CP.[PersonsID] 		= 	PSV.[CampusPersonsID]
WHERE	PSV.[mapJobsID] = @intJobsID
AND     CP.[mapEmployersID] is NULL
AND     CP.[PersonsID] is NULL

IF @@ERROR != 0 
	BEGIN
		SET @intError = 9

		GOTO ERRORHANDLER
	END

/******************************************************************
		Per TD #1598, if the Person ClassID in Campus is 50 (part time), 
		and is changed to NOT 50, then update 
		Salary1 and Salary7 with Salary1 from file.
*******************************************************************/

UPDATE	PSV
SET		PSV.[Salary7Value] = E.[Salary1Value],
		PSV.[Salary1Value] = E.[Salary1Value]
FROM	PersonSalaryValue50 PSV
		INNER JOIN PersonsCampus AS CP	ON 	CP.[mapJobsID] 		= 	PSV.[mapJobsID]
			AND	CP.[mapEmployersID] 	= 	PSV.[mapEmployersID]
			AND	CP.[PersonsID] 		= 	PSV.[CampusPersonsID]
		INNER JOIN camClasses AS CC		ON	CC.[eeClassID]		=	CP.[eeClassID]
			AND CC.[EmployersID]	=	CP.[mapEmployersID]
			AND CC.[EmployerKey]	= '50'
		INNER JOIN BAFFInEmployees AS E on 	CP.[mapJobsID] 		= 	E.[mapJobsID]
			AND	CP.[mapEmployersID] 	= 	E.[mapEmployersID]
			AND	CP.[SSN] 		= 	E.[SSN]
			AND E.[PersonStatusID] = '14'
		INNER JOIN camClasses AS C1		ON	C1.[eeClassID]		=	E.[ClassID]
			AND C1.[EmployersID]	=	E.[mapEmployersID]
			AND C1.[EmployerKey]	not in ('50')
WHERE	PSV.[mapJobsID] = @intJobsID

IF @@ERROR != 0 
	BEGIN
		SET @intError = 8

		GOTO ERRORHANDLER
	END

/******************************************************************
		Per TD #1598, if the Person ClassID in Campus is terminated, 
		and is a rehire, then update 
		Salary1 and Salary7 with Salary1 from file.
*******************************************************************/

UPDATE	PSV
SET		PSV.[Salary7Value] = E.[Salary1Value],
		PSV.[Salary1Value] = E.[Salary1Value]
FROM	PersonSalaryValue50 PSV
		INNER JOIN PersonsCampus AS CP	ON 	CP.[mapJobsID] 		= 	PSV.[mapJobsID]
			AND	CP.[mapEmployersID] 	= 	PSV.[mapEmployersID]
			AND	CP.[PersonsID] 		= 	PSV.[CampusPersonsID]
			AND CP.[eePersonStatusID] = 1
		INNER JOIN BAFFInEmployees AS E on 	CP.[mapJobsID] 		= 	E.[mapJobsID]
			AND	CP.[mapEmployersID] 	= 	E.[mapEmployersID]
			AND	CP.[SSN] 		= 	E.[SSN]
			AND E.[PersonStatusID] = '14'
		INNER JOIN camClasses AS C1		ON	C1.[eeClassID]		=	E.[ClassID]
			AND C1.[EmployersID]	=	E.[mapEmployersID]
			AND C1.[EmployerKey]	not in ('50')
WHERE	PSV.[mapJobsID] = @intJobsID

IF @@ERROR != 0 
	BEGIN
		SET @intError = 8

		GOTO ERRORHANDLER
	END


	
/******************************************************************
		Salary Processing:  Salary1 is frozen and will be inserted 
		for New Hires into CYSalary1 and NYSalary1 and CY Salary 7; 
		and Salary7 will never be updated by this interface
		
		Questions:
		1) Will Salary7 be on the file or Mapper has to copy it from
		Salary1?
			a) On the file: do nothing. mapFieldRelations already has
			records so that Salary1 & Salary7 will not update for non
			new hires. - NO
			b) Not on the file: set up code to copy CY salary1 to CY 
			salary7. - YES
		2) Is it allowable to update Salary7 for rehires?
			a) yes: do nothing. - YES
			b) no: need to copy Salary7 from campus to mapper. - NO
		3) How do we handle inserting/updating CY Salaries to NY salaries?
			EXEC sp_br_Advanced_Move_CYSalary_to_NYSalary @intEmployersID, @intJobsID, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0
			a) insert only: it is currently working fine for insert.
			Need to turn off update by setting all salary update values 
			to 0. -- YES....Salary1 Insert Only into NY Table.  
			b) insert & update: it is currently working fine. No change
			require. - NO
*******************************************************************/
/* TD 1598 - Removed the mapFieldRelations in MCC so we can update Salary 1 and
             Salary 7. Salary 1 and Salary 7 are updated only when class changes
             from 50 to 01 or 02 per logic above.

UPDATE	PSV
SET		PSV.[Salary7Value] = PSV.[Salary1Value]
FROM	PersonSalaryValue50 PSV
WHERE	PSV.[mapJobsID] = @intJobsID

IF @@ERROR != 0 
	BEGIN
		SET @intError = 7

		GOTO ERRORHANDLER
	END
*/


/******************************************************************
		Update NY Sal1	-	Rehire TD #1794 (updates done in Campus)
*******************************************************************/
INSERT	INTO mapExecuteStatements
		(
		[mapEmployersID],
		[mapJobsID],
		[mapServerAddressesID],
		[ProcessOrder],
		[GroupID],
		[SQL],
		[Completed]
		)
		(
		SELECT 	DISTINCT
				P.[mapEmployersID],                                               -- [mapEmployersID]
				P.[mapJobsID],                                                    -- [mapJobsID]
				J.[DestServerAddressID],                                         -- [mapServerAddressesID]
				-1,                                                 -- [ProcessOrder]
				NULL,                                                      -- [GroupID]
				'
				UPDATE	tn
				SET		[Salary1Value] = ' + CAST(Sal.[Salary1Value] AS varchar) + '
				FROM	NextYearSalaries AS tn
				WHERE	tn.[PersonsID] = '  + CAST(Sal.[CampusPersonsID] AS varchar) + '
				AND		[Salary1Value] != ' + CAST(Sal.[Salary1Value] AS varchar) + '
				AND		tn.[EmployersID] = ' + CAST(@intEmployersID AS VARCHAR) 
				,                                                          -- [SQL]
				0                                                    -- [Completed]
		FROM 	Persons50 AS P
				INNER JOIN PersonsCampus 		AS PC	ON	PC.[mapJobsID]			=	P.[mapJobsID]
														AND	PC.[SSN]				=	P.[SSN]
														AND	PC.[eePersonStatusID]	=	1
				INNER JOIN PersonSalaryValue50 AS Sal	ON	Sal.[mapJobsID]			=	P.[mapJobsID]
														AND	Sal.[PersonsID]			=	P.[PersonsID]
				INNER JOIN mapJobs	AS J				ON	J.[mapJobsID]			=	P.[mapJobsID]
		WHERE	P.[mapJobsID] = @intJobsID
		AND		P.[eePersonStatusID] = 14
		)

IF @@ERROR != 0 
	BEGIN
		SET @intError = 8

		GOTO ERRORHANDLER
	END

/******************************************************************
		Update NY Sal1	-	Class Change PT to FT TD #1794 (updates done in Campus)
*******************************************************************/
INSERT	INTO mapExecuteStatements
		(
		[mapEmployersID],
		[mapJobsID],
		[mapServerAddressesID],
		[ProcessOrder],
		[GroupID],
		[SQL],
		[Completed]
		)
		(
		SELECT 	DISTINCT
				P.[mapEmployersID],                                               -- [mapEmployersID]
				P.[mapJobsID],                                                    -- [mapJobsID]
				J.[DestServerAddressID],                                         -- [mapServerAddressesID]
				-1,                                                 -- [ProcessOrder]
				NULL,                                                      -- [GroupID]
				'
				UPDATE	tn
				SET		[Salary1Value] = ' + CAST(Sal.[Salary1Value] AS varchar) + '
				FROM	NextYearSalaries AS tn
				WHERE	tn.[PersonsID] = '  + CAST(Sal.[CampusPersonsID] AS varchar) + '
				AND		[Salary1Value] != ' + CAST(Sal.[Salary1Value] AS varchar) + '
				AND		tn.[EmployersID] = ' + CAST(@intEmployersID AS VARCHAR)
				,                                                          -- [SQL]
				0                                                    -- [Completed]
		FROM 	Persons50 AS P
				INNER JOIN camClasses AS C2		ON	C2.[eeClassID]					=	P.[eeClassID]
														AND C2.[EmployersID]		=	P.[mapEmployersID]
														AND C2.[EmployerKey]		not in ('50')
				INNER JOIN PersonsCampus 		AS PC	ON	PC.[mapJobsID]			=	P.[mapJobsID]
														AND	PC.[SSN]				=	P.[SSN]
														AND	PC.[eePersonStatusID]	=	14
				INNER JOIN camClasses AS C1		ON	C1.[eeClassID]					=	PC.[eeClassID]
														AND C1.[EmployersID]		=	PC.[mapEmployersID]
														AND C1.[EmployerKey]		in ('50')
				INNER JOIN PersonSalaryValue50 AS Sal	ON	Sal.[mapJobsID]			=	P.[mapJobsID]
														AND	Sal.[PersonsID]			=	P.[PersonsID]
				INNER JOIN mapJobs	AS J				ON	J.[mapJobsID]			=	P.[mapJobsID]
		WHERE	P.[mapJobsID] = @intJobsID
		AND		P.[eePersonStatusID] = 14
		)

IF @@ERROR != 0 
	BEGIN
		SET @intError = 8

		GOTO ERRORHANDLER
	END


	
RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem Updating AddressChangeDate with Campus AddressChangeDate'
			WHEN 2 THEN 'Error There was a Problem Updating AddressChangeDate with FileLoadDate'
			WHEN 3 THEN 'Error There was a Problem Updating LocationChangeDate with Campus LocationChangeDate'
			WHEN 4 THEN 'Error There was a Problem Updating LocationChangeDate with FileLoadDate'
			WHEN 5 THEN 'Error There was a Problem Updating LocationChangeDate And AddressChangeDate with HireDate'
			WHEN 6 THEN 'Error! There was a Problem Updating eePersonStatusID for Death.'
			WHEN 7 THEN 'Error! There was a Problem Updating Salary7 with Salary1 in CY.'
			WHEN 8 THEN 'Error! There was a Problem Updating Salary7 for ClassID 50 change.'
			WHEN 8 THEN 'Error! There was a Problem Updating Salary7 for New Hire. '
			
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
