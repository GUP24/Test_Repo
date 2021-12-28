CREATE PROCEDURE stage.sp_insert_mapFileLoadLog
(
	@intJobId int,
	@FileName varchar(1500),
	@FileSize numeric(9),
	@FileDateTime smalldatetime,
	@LoadDateTime smalldatetime,
	@intLoadLogID int output
)

AS

/******************************************************************
Purpose :	This Proc will insert data into the mapFileLoadLog table
			and return the mapFileLoadLogID generated from the insert

Inputs  :	@intJobId
			@FileName
			@FileSize
			@FileDateTime
			@LoadDateTime

Returns :   @intLoadLogID - the mapFileLoadLogID generated from the
							insert

Authors	:	Jeremy Gannaway		08/12/2012

History	:	

Notes	:

*******************************************************************/

INSERT INTO	mapFileLoadLog
(
	 mapJobsID
	,FileName
	,FileSize
	,FileDateTime
	,LoadDateTime
)
SELECT
	 @intJobId
	,@FileName
	,@FileSize
	,@FileDateTime
	,@LoadDateTime
	
SET @intLoadLogID = SCOPE_IDENTITY()
	
RETURN


go
dba.stagetodbo
go
