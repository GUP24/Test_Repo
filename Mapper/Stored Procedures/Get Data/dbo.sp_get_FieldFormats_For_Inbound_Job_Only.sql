if exists (select * from sysobjects where id = object_id(N'[dbo].[_sp_JobLogic_TEMPLATE_Inbound]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_get_FieldFormats_For_Inbound_Job_Only]
GO

--EXEC DBA.StageToDbo     


 /****** Object:  Stored Procedure dbo.sp_get_FieldFormats_For_Inbound_Job_Only    Script Date: 2002-05-13 3:23:37 PM ******/  
CREATE procedure [STAGE].[sp_get_FieldFormats_For_Inbound_Job_Only]  
 (   
  @intmapEmployersID  AS int,  
  @intmapJobsID  AS int,
  @mapFileFormatID as int=NULL
 )  
  
as  
  
BEGIN  
  
/*  
** PRODUCTION DATE:  
**  
** CREATION DATE:   11/15/2005  
** AUTHOR:      Thuy Bui  
** PURPOSE:     To retrieve all field formats used for a particular inbound job  
**  
** MODIFICATION HISTORY:  
** 11/08/2010 Add additional parameter to allow filtering ( G Finn)
*/  
 
	SELECT mt.TableName, mrt.RecordType, mff.*  
	FROM mapJobsFileFormats AS mjff  
	  INNER JOIN mapFieldFormats AS mff  ON  mff.mapFileFormatsID  =  mjff.mapFileFormatsID  
	  INNER JOIN mapTables AS mt    ON  mt.mapTablesID    =  mff.mapTablesID  
			   AND mt.TableName NOT LIKE 'DataOut%'  
	  INNER JOIN mapRecordTypes AS mrt  ON  mrt.mapRecordTypesID  =  mt.mapRecordTypesID  
	WHERE mapJobsID   =  @intmapJobsID  
	AND  mjff.Active  =  1  
	AND  mff.FileActive  =  1  
	AND  mff.TableActive =  1  
	AND  (mjff.mapFileFormatsID =@mapFileFormatID OR @mapFileFormatID IS NULL)
	ORDER BY  
	  mt.TableName,  
	  FieldOrder  
END
  
