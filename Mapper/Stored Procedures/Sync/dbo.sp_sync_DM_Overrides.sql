CREATE PROCEDURE stage.sp_sync_DM_Overrides
								(
								@intJobsID 	as int
								)


AS


/******************************************************************
Purpose :	This Proc will sync DataMoverOverrides on a Group basis per job

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Richard W Collins		1/22/2009	TD #3381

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


SELECT	mjo.*,mjog.GroupName,mjog.GroupDesc
FROM	mapJobsDataMoverOverrides mjo
		inner join mapDataMoverOverrideGroups mjog
			on mjog.mapDataMoverOverrideGroupID = mjo.mapDataMoverOverrideGroupID
WHERE	mapJobsID = @intJobsID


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
