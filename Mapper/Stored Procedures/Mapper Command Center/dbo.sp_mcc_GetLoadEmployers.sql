CREATE PROCEDURE stage.sp_mcc_GetLoadEmployers
								(	
									@intLoginID	as int
								)

AS


/******************************************************************
Purpose :	This Proc will Track the Changes between the Delta Dental Files


Inputs  :   EmployersID
			JobID
		
Returns :   0 		- Fail
			LoginID - Success
			-1 		- Password Change Required

Authors	:	Christopher Richards		9/18/2002

History:	

Notes:		

Sample:

DECLARE	@varValue	varchar(255)

exec 	sp_$SPName 'BenefitAmericaTaxID', @varValue OUTPUT

SELECT	@varValue

*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE	@intAdminLevel	int

/*************************************************
Verify the User Exists in the Database
*************************************************/

SELECT	@intAdminLevel = AdminLevel
FROM	mccLogin
WHERE	mccLoginID = @intLoginID

IF	(@intAdminLevel IN (1,2,3))
	BEGIN
	
	--SELECT	DISTINCT E.mapEmployersID, '[' + CAST(E.mapEmployersID as varchar) + '] ' + E.EmployerName as [EmployerName]
	SELECT	DISTINCT E.mapEmployersID, E.EmployerName 
	FROM	mapEmployers E
			INNER JOIN mapJobs J ON E.mapEmployersID = J.mapEmployersID
	WHERE	J.Direction = 'IN'
	AND		J.ActiveJob = 1
	ORDER BY E.EmployerName
	
	END
ELSE
	BEGIN
	
	--SELECT	DISTINCT E.mapEmployersID, '[' + CAST(E.mapEmployersID as varchar) + '] ' + E.EmployerName as [EmployerName]
	SELECT	DISTINCT E.mapEmployersID, E.EmployerName 
	FROM	mapEmployers E
			INNER JOIN mccLoginLoadEmployer L ON E.mapEmployersID = L.mapEmployersID
			INNER JOIN mapJobs J ON E.mapEmployersID = J.mapEmployersID
	WHERE	L.mccLoginID = @intLoginID
	AND		J.Direction = 'IN'
	AND		J.ActiveJob = 1
	ORDER BY E.EmployerName
	
	END

IF @@ERROR != 0 
	BEGIN
	SET 	@intError = 1
	GOTO	ERRORHANDLER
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
