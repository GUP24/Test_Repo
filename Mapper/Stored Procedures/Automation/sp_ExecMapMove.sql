
/****** Object:  Stored Procedure dbo.sp_ExecMapMove ******/
/****** Procedure to call procedures to insert data in the eecampus clone tables  ******/
CREATE procedure sp_ExecMapMove (	@intEmployersId int, 
				      	@intJobId int,
				  	@intProcessOrder int)
AS
DECLARE @varTableName varchar(30) 
DECLARE @varSQL varchar(500)
	
	SELECT DISTINCT @varTableName = MT.TableName
	FROM mapFieldFormats MFF,mapJobsFileFormats MJFF, MapTables MT
        Where MJFF.MapJobsId = @intJobId
        AND MJFF.MapFileFormatsId = MFF.MapFileFormatsId
        AND MJFF.Active = 1
        AND MT.MapTablesID = MFF.MapTablesID  
	Order By FieldOrder

	IF @varTableName IS NULL
	BEGIN
		RAISERROR  ('Table Name for Job : %d could not be found.',16,2,@intJobId)
		RETURN
	END 


	SELECT @varSQL = 'EXECUTE sp_' + @varTableName + ' ' + CONVERT(VARCHAR(10),@intEmployersId)
			 +  ', ' + CONVERT(VARCHAR(10),@intJobId) +  ', ' + CONVERT(VARCHAR(10),@intProcessOrder)
	exec(@varSQL)

