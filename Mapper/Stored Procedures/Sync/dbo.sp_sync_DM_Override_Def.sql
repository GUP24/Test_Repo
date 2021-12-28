CREATE PROCEDURE stage.sp_sync_DM_Override_Def
								(
								@intJobsID 	as int
								)


AS


/******************************************************************
Purpose :	This Proc will sync DataMoverOverrides

Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Richard W Collins		1/22/2009	TD #3381

History:	

Notes:		

*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)


SELECT	mdmo.mapDataMoverOverrideID,-- as [OverrideID],
		mdmo.mapDataMoverOverrideGroupID,-- as [Group ID],
		mdmo.mapDataMoverID, 
		mdmo.mapDMFromClauseID,-- as [From ID], 
		mdmo.mapDMWhereClauseID,-- as [Where ID], 
		mdmo.BlockDataMover,-- as [Block]--,
		ISNULL(dmf.FromWhereClause ,'') as [From Override], 
		ISNULL(dmw.FromWhereClause,'') as [Where Override]
		
FROM	mapJobsDataMoverOverrides mjo
		inner join mapDataMoverOverrideGroups mjog
			on mjog.mapDataMoverOverrideGroupID = mjo.mapDataMoverOverrideGroupID
		inner join mapDataMoverOverrides mdmo
			on mdmo.mapDataMoverOverrideGroupID = mjog.mapDataMoverOverrideGroupID
		left join mapDMClause dmf
			on dmf.mapDMClauseID = mdmo.mapDMFromClauseID
		left join mapDMClause dmw
			on dmw.mapDMClauseID = mdmo.mapDMWhereClauseID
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
