CREATE PROCEDURE stage.sp_Update_Mapper_Data_PERA
								(
								@intEmployersID 	as int, 
								@intJobsID 			as int
								)

AS


/******************************************************************
Purpose :	This Proc will 

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Thuy Bui		01/05/2005

History:	Thuy Bui		01/05/2005	Created

			Thuy Bui		01/27/2005	ClassID & Orgfield1ID should be inserted but never updated on the interface.

			Thuy Bui		02/24/2005	If possible please update the addresschangedate whenever address1, address2, 
										city, state or zip code gets updated.

			Nathan Johnson	03/22/2005	Modified
										Per TD #3565, if the PersonStatus in Campus is Death, don't update 
										PersonStatusId and Death Date from the interface.	
		
			Thuy Bui		05/25/2005	Version 2005.06
										When a person goes from PersonStatusId 4 to PersonStatusId 1 or 3 Client will not 
										put in a LOA date on the file.  Therefore, perform the following logic:
										If a member’s PersonStatusId is 4 (Inactive) in Campus and 1 (Terminated) on the 
										file then do not update the LOA date in Campus, update LOA Return date to one day
										prior to the Termination date.
										If a member’s PersonStatusId changes from 4 (Inactive) to 3 (Retirement) then keep
										the LOA date in Campus.  Do not update the LOA date.
										
			Richard Collins	06/02/2005	Version 2005.08
										If a member’s PersonStatusId changes to 3 (Retirement) then do not update the HireDate 
										and AdjustedHireDate by the interface	
										
			Anthony Bowman	02/25/2011	Added logic to add Initial User Name
			
			Jeremy Gannaway	03/01/2011	Changed the Inital User Name logic slightly	
			
			Jeremy Gannaway 06/12/2012	Added reg key OverrideHireDateForInserts to allow modification of HireDate for Inserts (QC 161056)
			
			Bobby Viall		08/15/2012	Added an update for P.EmployerKey to the InitialUserName logic (QC 164967)
			
Notes:		

Sample:

exec 	sp_Update_Mapper_Data_PERA 68, 619
*******************************************************************/

SET NOCOUNT ON

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	SET @intEmployersID 		= 	68
	SET @intJobsID 				= 	619	
*/


/******************************************************************
		Do not update ClassID and OrgField1ID
*******************************************************************/
UPDATE	P
SET		[eeClassID]		=	CP.[eeClassID],
		[ClassDate]		=	CP.[ClassDate]
FROM	Persons50 AS P
		INNER JOIN PersonsCampus AS CP	ON 	CP.[mapJobsID] 		= 	P.[mapJobsID]
										AND	CP.[EmployersID] 	= 	P.[EmployersID]
										AND	CP.[PersonsID] 		= 	P.[CampusPersonsID]
										AND	CP.[eeClassID]		!=	P.[eeClassID]
WHERE	P.[mapJobsID] 	= 	@intJobsID


IF @@ERROR != 0 
	BEGIN
		SET @intError = 1

		GOTO ERRORHANDLER
	END


UPDATE	P
SET		[OrgField1ID]		=	CP.[OrgField1ID]
FROM	PersonOrgValue50 AS P
		INNER JOIN PersonOrgValueCampus AS CP	ON 	CP.[mapJobsID] 		= 	P.[mapJobsID]
												AND	CP.[EmployersID] 	= 	P.[EmployersID]
												AND	CP.[PersonsID] 		= 	P.[CampusPersonsID]
												AND	CP.[OrgField1ID]	!=	ISNULL(P.[OrgField1ID], 0)
WHERE	P.[mapJobsID] 	= 	@intJobsID


IF @@ERROR != 0 
	BEGIN
		SET @intError = 2

		GOTO ERRORHANDLER
	END


/******************************************************************
		For Address changes - populate the address change date field with the file send date.
		If possible please update the addresschangedate whenever address1, address2, city, state 
		or zip code gets updated.
		For location changes - populate the location change date field with the file send date. 
*******************************************************************/
UPDATE	P
SET		[AddressChangeDate]		=	CONVERT(varchar, GETDATE(), 101)
FROM	Persons50 AS P
		INNER JOIN PersonsCampus AS CP	ON 	CP.[mapJobsID] 		= 	P.[mapJobsID]
										AND	CP.[EmployersID] 	= 	P.[EmployersID]
										AND	CP.[PersonsID] 		= 	P.[CampusPersonsID]
										AND	(
												CP.[Address]	!=	P.[Address]		OR
												CP.[Address2]	!=	P.[Address2]	OR
												CP.[City]		!=	P.[City]		OR
												CP.[State]		!=	P.[State]		OR
												CP.[Zip]		!=	P.[Zip]	
											)
WHERE	P.[mapJobsID] 	= 	@intJobsID


UPDATE	P
SET		[LocationChangeDate]	=	CONVERT(varchar, GETDATE(), 101)
FROM	Persons50 AS P
		INNER JOIN PersonsCampus AS CP	ON 	CP.[mapJobsID] 				= 	P.[mapJobsID]
										AND	CP.[EmployersID] 			= 	P.[EmployersID]
										AND	CP.[PersonsID] 				= 	P.[CampusPersonsID]
										AND	CP.[EmployersLocationID]	!=	P.[EmployersLocationID]
WHERE	P.[mapJobsID] 	= 	@intJobsID


/******************************************************************
		Note UP EDI: 
		ClassChangeDate should be updated with the file send date, 
		when Campus inserted the ClassID.

		QC 207255 - LSH 2/24/17 - Changed ClassDate to be greater of
		current date or hire date.
*******************************************************************/
UPDATE	P
SET		[ClassDate]		= case
							when getdate() >= HireDate
								then CONVERT(varchar, GETDATE(), 101)
							else
								HireDate
							end
--SET		[ClassDate]		=	CONVERT(varchar, GETDATE(), 101)
FROM	Persons50 AS P
WHERE	P.[mapJobsID] 		= 	@intJobsID
AND		P.[CampusPersonsID]	IS	NULL


IF @@ERROR != 0 
	BEGIN
		SET @intError = 3

		GOTO ERRORHANDLER
	END


/******************************************************************
		Per TD #3565, if the PersonStatus in Campus is Death, 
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
		SET @intError = 4

		GOTO ERRORHANDLER
	END


/******************************************************************
		Thuy Bui		05/25/2005	Version 2005.06
		Reset errorflag & changeflag for record w/
		PersonStatus_Retire_Active & PersonStatus_LOA_Term errors
*******************************************************************/
DECLARE @intmapErrorCodesID	int


SELECT	@intmapErrorCodesID 	= 	[mapErrorCodesID]
FROM 	mapErrorCodes
WHERE 	LOWER(rtrim(ltrim([StoredProcedure]))) = 'PersonStatus_Retire_Active'


IF ISNULL(@intmapErrorCodesID, 0) > 0
	BEGIN
		UPDATE	P
		SET		[ChangeFlag] = NULL
		FROM	BAFFInEmployees AS E
				INNER JOIN Persons50 AS P	ON	P.[mapJobsID]	=	E.[mapJobsID]
											AND P.[SSN]			=	E.[SSN]
											AND ISNULL(P.[ChangeFlag], '')	=	'E'
		WHERE	E.[mapJobsID] = @intJobsID
		AND		ISNULL(E.[ErrorFlag], 0) = @intmapErrorCodesID


		UPDATE	E
		SET		[ErrorFlag] = NULL
		FROM	BAFFInEmployees AS E
		WHERE	E.[mapJobsID] = @intJobsID
		AND		ISNULL(E.[ErrorFlag], 0) = @intmapErrorCodesID


		DELETE 	
		FROM	mapErrors
		WHERE 	[mapJobsID] 		= 	@intJobsID
		AND		[mapErrorCodesID]	=	@intmapErrorCodesID
	END


SELECT	@intmapErrorCodesID 	= 	[mapErrorCodesID]
FROM 	mapErrorCodes
WHERE 	LOWER(rtrim(ltrim([StoredProcedure]))) = 'PersonStatus_LOA_Term'


IF ISNULL(@intmapErrorCodesID, 0) > 0
	BEGIN
		UPDATE	P
		SET		[ChangeFlag] = NULL
		FROM	BAFFInEmployees AS E
				INNER JOIN Persons50 AS P	ON	P.[mapJobsID]	=	E.[mapJobsID]
											AND	P.[SSN]			=	E.[SSN]
											AND ISNULL(P.[ChangeFlag], '')	=	'E'
		WHERE	E.[mapJobsID] = @intJobsID
		AND		ISNULL(E.[ErrorFlag], 0) = @intmapErrorCodesID


		UPDATE	E
		SET		[ErrorFlag] = NULL
		FROM	BAFFInEmployees AS E
		WHERE	E.[mapJobsID] = @intJobsID
		AND		ISNULL(E.[ErrorFlag], 0) = @intmapErrorCodesID


		DELETE 	
		FROM	mapErrors
		WHERE 	[mapJobsID] 		= 	@intJobsID
		AND		[mapErrorCodesID]	=	@intmapErrorCodesID
	END
	

/******************************************************************
		Thuy Bui		05/25/2005	Version 2005.06
		
		When a person goes from PersonStatusId 4 to PersonStatusId 1 or 3 Client will not 
		put in a LOA date on the file.  Therefore, perform the following logic:
		
		If a member’s PersonStatusId is 4 (Inactive) in Campus and 1 (Terminated) on the 
		file then do not update the LOA date in Campus, update LOA Return date to one day
		prior to the Termination date.
		
		If a member’s PersonStatusId changes from 4 (Inactive) to 3 (Retirement) then keep
		the LOA date in Campus.  Do not update the LOA date.
		
		QC 207255 - LSH 2/24/17 - Changed LeaveOfAbsenceDate to be null
		
*******************************************************************/
UPDATE	P
SET		[LeaveofAbsenceDate] 		= 	null,
--SET		[LeaveofAbsenceDate] 		= 	CP.[LeaveofAbsenceDate],
		[LeaveofAbsenceReturnDate]	=	CONVERT(varchar, DATEADD(dd, -1, P.[TerminationDate]), 101)
FROM	Persons50 AS P
		INNER JOIN PersonsCampus AS CP	ON 	CP.[mapJobsID] 			= 	P.[mapJobsID]
										AND	CP.[EmployersID] 		= 	P.[EmployersID]
										AND	CP.[PersonsID] 			= 	ISNULL(P.[CampusPersonsID], 0)
										AND	CP.[eePersonStatusID]	=	4
WHERE	P.[mapJobsID] = @intJobsID
AND		P.[CampusPersonsID]	IS NOT NULL
AND		P.[eePersonStatusID]	=	1


IF @@ERROR != 0 
	BEGIN
		SET @intError = 5

		GOTO ERRORHANDLER
	END

/* QC 207255 - LSH 2/24/17 - Changed LeaveOfAbsenceDate to be null */

UPDATE	P
SET		[LeaveofAbsenceDate] 		= 	null
--SET		[LeaveofAbsenceDate] 		= 	CP.[LeaveofAbsenceDate]
FROM	Persons50 AS P
		INNER JOIN PersonsCampus AS CP	ON 	CP.[mapJobsID] 			= 	P.[mapJobsID]
										AND	CP.[EmployersID] 		= 	P.[EmployersID]
										AND	CP.[PersonsID] 			= 	ISNULL(P.[CampusPersonsID], 0)
										AND	CP.[eePersonStatusID]	=	4
WHERE	P.[mapJobsID] = @intJobsID
AND		P.[CampusPersonsID]	IS NOT NULL
AND		P.[eePersonStatusID]	=	3


IF @@ERROR != 0 
	BEGIN
		SET @intError = 6

		GOTO ERRORHANDLER
	END



/* QC 207255 - LSH 2/24/17 - Added LeaveOfAbsenceDate to be null */

UPDATE	P
SET		[LeaveofAbsenceDate] 		= 	null
FROM	Persons50 AS P
		INNER JOIN PersonsCampus AS CP	ON 	CP.[mapJobsID] 			= 	P.[mapJobsID]
										AND	CP.[EmployersID] 		= 	P.[EmployersID]
										AND	CP.[PersonsID] 			= 	ISNULL(P.[CampusPersonsID], 0)
										AND	CP.[eePersonStatusID]	=	4
WHERE	P.[mapJobsID] = @intJobsID
AND		P.[CampusPersonsID]	IS NOT NULL
AND		P.[eePersonStatusID]	=	14


--/******************************************************************
--		Richard W Collins		06/02/2005	Version 2005.08
				
--		If a member’s PersonStatusId changes to 3 (Retirement) then 
--		do not update the HireDate and AdjustedHireDate by the interface		
		
--*******************************************************************/

--UPDATE	P
--SET		[HireDate] 						= 	CP.[HireDate],
--		[AdjustedHireDate] 				= 	CP.[AdjustedHireDate]
--FROM	Persons50 AS P
--		INNER JOIN PersonsCampus AS CP	ON 	CP.[mapJobsID] 			= 	P.[mapJobsID]
--										AND	CP.[EmployersID] 		= 	P.[EmployersID]
--										AND	CP.[PersonsID] 			= 	ISNULL(P.[CampusPersonsID], 0)
--WHERE	P.[mapJobsID] = @intJobsID
--AND		P.[CampusPersonsID]	IS NOT NULL
--AND		P.[eePersonStatusID]	=	3


--IF @@ERROR != 0 
--	BEGIN
--		SET @intError = 7

--		GOTO ERRORHANDLER
--	END	

UPDATE	P
SET		[HireDate] 						= 	CP.[HireDate],
		[AdjustedHireDate] 				= 	CP.[AdjustedHireDate]
FROM	Persons50 AS P
		INNER JOIN PersonsCampus AS CP	ON 	CP.[mapJobsID] 			= 	P.[mapJobsID]
										AND	CP.[EmployersID] 		= 	P.[EmployersID]
										AND	CP.[PersonsID] 			= 	ISNULL(P.[CampusPersonsID], 0)
WHERE	P.[mapJobsID] = @intJobsID
AND		P.[CampusPersonsID]	IS NOT NULL
and		(P.eePersonStatusID != 14 or CP.eePersonStatusID != 1)


IF @@ERROR != 0 
	BEGIN
		SET @intError = 7

		GOTO ERRORHANDLER
	END	


/******************************************************************                  
  Set InitialUserName                
*******************************************************************/      
UPDATE	P  
SET		EmployerKey		= P.InitialUserName,
		InitialUserName = P.UserName
FROM	Persons50 P  
WHERE	mapJobsID		= @intJobsID	


/******************************************************************                  
  Update HireDate                
*******************************************************************/   

DECLARE @varHireDate VARCHAR(255)

SELECT @varHireDate = Value 
FROM mapJobsRegistry 
WHERE mapJobsID = @intJobsID 
	AND KeyValue = 'OverrideHireDateForInserts'

IF (@varHireDate IS NOT NULL AND ISDATE(@varHireDate) = 1)
BEGIN	
	UPDATE P
	SET HireDate = CONVERT(DATETIME, @varHireDate)
	FROM Persons50 P
		LEFT JOIN PersonsCampus CP
			ON P.mapJobsID = CP.mapJobsID
			AND P.SSN = CP.SSN
	WHERE P.mapJobsID = @intJobsID
		AND CP.PersonsID IS NULL
		AND P.eePersonStatusID = 14
		AND P.HireDate >= '2012-01-24'
END


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error! There was a Problem Updating eeClassID.'
			WHEN 2 THEN 'Error! There was a Problem Updating OrgField1ID.'
			WHEN 3 THEN 'Error! There was a Problem Updating ClassDate.'
			WHEN 4 THEN 'Error! There was a Problem Updating eePersonStatusID for Death.'
			WHEN 5 THEN 'Error! There was a Problem Updating LeaveofAbsenceDate &  LeaveofAbsenceReturnDate for Terminated.'
			WHEN 6 THEN 'Error! There was a Problem Updating LeaveofAbsenceDate for Retired.'
			WHEN 7 THEN 'Error! There was a Problem Updating HireDate & AdjustedHireDate for Retired.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
