Create Procedure stage.sp_Get_Report_Headings    
 (    
 @intJobId Int,    
 @intFileCreatorId Int    
 )    
As Begin    
--SET FMTONLY OFF;     
Set NoCount On    
    
/******************************************************************    
Purpose : This Proc will return the Headings for the fields in the Field Formats table that     
    is referenced in the mapFileCreator record.    
    Used to add column headings to Excel reports when page headings are required above them.    
    
Inputs :    
    
Returns : None    
    
Authors : Sean Macklin    
    
History: 23-Jan-2015    
-- EXEC DBA.StageToDBO
*******************************************************************/    
Declare @i Int    
Declare @FCount Int    
Declare @RetStr1 NVarChar (Max)    
--Declare @RetStr2 NVarChar (Max)    
    
Begin Try    
 Select @FCount = MAX (FieldOrder), @i = 1    
 From mapFileCreator FC    
 Inner Join mapFieldFormats FF On FF.mapFileFormatsId = FC.mapFileFormatsId    
 Where FC.mapFileCreatorID = @intFileCreatorId    
  And FC.mapJobsID = @intJobId    
    
 Set @RetStr1 = 'Select Top 1 '      
 --Set @RetStr2 = 'Union Select '      
    
 While @i <= @FCount    
 Begin    
  If @i > 1    
 Begin   
  --Set @RetStr2 = @RetStr2 + ', ' ;  
  Set @RetStr1 = @RetStr1 + ', ' ;  
    End   
      
  --Set @RetStr1 = @RetStr1 + 'Field' + CONVERT (VarChar,@i)     
      
  Set @RetStr1 = @RetStr1 + ''''    
         + (Select FF.HeaderName    
          From mapFileCreator FC    
          Inner Join mapFieldFormats FF On FF.mapFileFormatsId = FC.mapFileFormatsId    
          Where FC.mapFileCreatorID = @intFileCreatorId    
          And FF.FieldOrder = @i)    
          + '''' + ' As Field' + CONVERT (VarChar,@i)     
            
  Set @i = @i + 1    
 End    
-- Set @RetStr = @RetStr + ' Into ##Tmp '    
-- Exec (@RetStr)    
   Set @RetStr1 = @RetStr1 + ' FROM DataIOGenericBAS ' ;  
   --Set @RetStr1 = @RetStr1 + @RetStr2;  
   --Set @RetStr1 = @RetStr1 + @RetStr2;  
-- Exec (@RetStr)    
 -- Print @RetStr  
 exec sp_executesql @RetStr1    
    
End Try    
Begin Catch    
 If @FCount Is Null    
 Begin    
  RAISERROR('sp_Get_Report_Headings - File Creator Id not for this job', 16, 1)      
 End    
 Else    
  RAISERROR('sp_Get_Report_Headings - Error in File Header Step, No fields found', 16, 1)      
End Catch    
    
End 
go
dba.stagetodbo
go
