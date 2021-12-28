
/****** Object:  Stored Procedure dbo.sp_ExecMapMove ******/
/****** Procedure to call procedures to insert data in the eecampus clone tables  ******/
CREATE procedure stage.sp_ExecMapMove (	@intEmployersId int, 
				      	@intJobId int,
				  	@intProcessOrder int)
AS
DECLARE @varTableName varchar(30) 
DECLARE @varSQL varchar(500)
	
	SELECT DISTINCT @varTableName = MT.TableName
	FROM mapFieldFormats MFF
		inner join mapJobsFileFormats MJFF
			on MJFF.MapJobsId = @intJobId
				AND MJFF.MapFileFormatsId = MFF.MapFileFormatsId
				AND MJFF.Active = 1
		inner join  MapTables MT
			on MT.MapTablesID = MFF.MapTablesID  

	IF @varTableName IS NULL
	BEGIN
		RAISERROR  ('Table Name for Job : %d could not be found.',16,2,@intJobId)
		RETURN
	END 


	SELECT @varSQL = 'EXECUTE sp_' + @varTableName + ' ' + CONVERT(VARCHAR(10),@intEmployersId)
			 +  ', ' + CONVERT(VARCHAR(10),@intJobId) +  ', ' + CONVERT(VARCHAR(10),@intProcessOrder)
	exec(@varSQL)

go
dba.stagetodbo
go
