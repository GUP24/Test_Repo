CREATE PROCEDURE stage.sp_sync_JobsTables
(
	@intJobsID 	as int
)

AS

SET NOCOUNT ON
/******************************************************************
Purpose	:	This Proc will return the data in mapJobsTables
Inputs	:	JobID		
Returns	:	
Authors	:	Jeremy Gannaway		03/06/2014		QC# 190434
History	:	
Notes	:
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

DECLARE @intBusinessAreaID INT
DECLARE @intInterfaceTypeID INT

--get biz area and interface type
SELECT @intBusinessAreaID = mapBusinessAreaID, @intInterfaceTypeID = mj.mapInterfaceTypeID
FROM mapJobs mj
	INNER JOIN mapInterfaceTypes it
		ON mj.mapInterfaceTypeID = it.mapInterfaceTypeID
WHERE mj.mapJobsID = @intJobsID

SELECT jt.*, mt.TableName
FROM mapJobsTables jt
	INNER JOIN mapTables mt
		ON jt.mapTablesID = mt.mapTablesID
WHERE mapJobsID = @intJobsID
	OR mapInterfaceTypeID = @intInterfaceTypeID
	OR mapBusinessAreaID = @intBusinessAreaID
ORDER BY mapBusinessAreaID, mapInterfaceTypeID, mapJobsID, mapTablesID

IF @@ERROR != 0 
BEGIN
	GOTO ERRORHANDLER
END

RETURN

ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 'Error There was a problem retrieving the data'			

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
