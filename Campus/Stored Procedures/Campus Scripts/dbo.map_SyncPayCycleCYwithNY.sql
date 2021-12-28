   
if exists (select * from sysobjects where id = object_id(N'[dbo].[map_SyncPayCycleCYwithNY]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[map_SyncPayCycleCYwithNY]
GO



CREATE PROCEDURE [dbo].[map_SyncPayCycleCYwithNY]
								(
								@intPersonsID 		as int,
								@intAuditLoginID	as int
								)

AS


/******************************************************************
Purpose :	This proc will update NY PayCycle to be the same as CY PayCycle

Inputs  :   @intPersonsID	the CampusPersonsID
		
Returns :   None

Authors	:	Christopher Richards	11/20/2002

History:	Christopher Richards	11/20/2002	Created

Notes:		

Sample:

EXEC	map_SyncPayCycleCYwithNY	0

*******************************************************************/

DECLARE	@intError		int

DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)
DECLARE	@vcSQL			varchar(4000)


/*
DECLARE	@intPersonsID	int

SET @intPersonsID 		= 1
*/

SET NOCOUNT ON

/*****************
Update the NY PayCycle if it is Different than the Current Year
*****************/
UPDATE	NYS
SET		PayCycleID = NYCYC.PayCycleID,
		AuditLogonID = @intAuditLoginID
FROM	Persons P
		INNER JOIN PayCycle 		CYC 	ON P.EmployersID = CYC.EmployersID
											AND P.PayCycleID = CYC.PayCycleID
		INNER JOIN NextYearPayCycle	NYCYC	ON CYC.EmployerKey = NYCYC.EmployerKey
											AND CYC.EmployersID = NYCYC.EmployersID
		INNER JOIN NextYearSalaries	NYS		ON P.PersonsID = NYS.PersonsID
WHERE	P.PersonsID = @intPersonsID
AND		NYS.PayCycleID != NYCYC.PayCycleID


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
			WHEN 1 THEN 'Error Updating the Record for Person ' + CAST(@intPersonsID as varchar)
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

GO

GRANT EXECUTE ON [dbo].[map_SyncPayCycleCYwithNY] TO eeMapper
GRANT EXECUTE ON [dbo].[map_SyncPayCycleCYwithNY] TO eeCampus

GO

