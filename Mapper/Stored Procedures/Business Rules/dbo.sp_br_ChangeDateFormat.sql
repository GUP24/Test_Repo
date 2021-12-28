CREATE procedure [STAGE].[sp_br_ChangeDateFormat](@intEmployersId int,      
           @intJobsId int,      
           @varTableName varchar(255),      
           @varFieldName varchar(255),      
           @intCONVERTCode int,      
           @intPrintSQLOnly int = 0)      
            
/******************************************************************      
Purpose :   Modify the Date Format of a Field in a Column      
      
Inputs  :   EmployersID      
   JobID      
   The Table to be affected      
   The Field that will be Changed      
        
   intCONVERTCode --Use standard Date Convert Codes or one of the following      
    101 mm/dd/ccyy      
    112 ccyymmdd      
    993 mmdd      
    994 ccyy-mm-dd      
    995 ccyymmddhhmm      
    996 mm/dd/yy      
    997 mmddyy      
    998 mmddyyhhnnss      
    999 mmddccyy      
    1000 mm/dd/ccyy hh:mm:ss (24h)      
    1001 ccyymmdd_hh.mm.ss      
    1002 ccyymmdd_hhmmss      
    1003 mmddccyy_mmss     
	1004 ccyymmddhhmmss
	1005 ccyymm
    
   Richard W Collins - 2/24/2009 - Modified to remove join on EmployersID as this can be overridden      
    
 Gaye Finn   4/8/2011  Added new Convert Code = 1001 (ccyymmdd_hh.mm.ss)    

 Larry Huse 3/14/16 - Added new convert code = 1002 (ccyymmdd_hhmmss) QC #205126
      
	Larry Huse 11/11/16 - Added new convert code = 1003 (ccyymmdd_mmss) QC #206639    

	Larry Huse 9/12/17 - Added new convert code = 1004 (ccyymmddhhmmss) QC 207635
Returns :   None      
*******************************************************************/      
      
AS      
      
      
DECLARE @varSQL  varchar(2000)      
      
SET NOCOUNT ON      
      
SELECT @varSQL = CASE @intCONVERTCode      
  WHEN 993 THEN      
     'UPDATE [' + @varTableName + ']' +      
     ' SET [' + @varFieldName + '] =       
      REPLACE(LEFT(CONVERT(varchar, CAST([' + @varFieldName + '] as datetime),101),5),''/'','''')      
      WHERE mapJobsID = ' + CAST(@intJobsID as varchar) +      
      ' AND ([' + @varFieldName + '] IS NOT NULL OR LTRIM(RTRIM(LEN([' + @varFieldName + '])))>0)' +      
      ' AND ISDATE([' + @varFieldName + ']) = 1'       
  WHEN 994 THEN      
     'UPDATE [' + @varTableName + ']' +      
     ' SET [' + @varFieldName + '] =       
      LEFT(CONVERT(varchar, CAST([' + @varFieldName + '] as datetime),120),10)      
      WHERE mapJobsID = ' + CAST(@intJobsID as varchar) +      
      ' AND ([' + @varFieldName + '] IS NOT NULL OR LTRIM(RTRIM(LEN([' + @varFieldName + '])))>0)' +      
      ' AND ISDATE([' + @varFieldName + ']) = 1'        
  WHEN  995 THEN -- mmddyyhhnnss      
     'UPDATE [' + @varTableName + ']' +      
     ' SET [' + @varFieldName + '] =       
      REPLACE(CONVERT(VARCHAR, [' + @varFieldName + '], 112), ''/'', '''')      
      + REPLACE(SUBSTRING(CONVERT(VARCHAR, [' + @varFieldName + '], 113),13,5), '':'', '''')' +      
     ' WHERE mapJobsID = ' + CAST(@intJobsID as varchar) +      
      ' AND ([' + @varFieldName + '] IS NOT NULL OR LTRIM(RTRIM(LEN([' + @varFieldName + '])))>0)' +      
      ' AND ISDATE([' + @varFieldName + ']) = 1'      
  WHEN 996 THEN -- mm/dd/yy      
          'UPDATE [' + @varTableName + ']      
     SET [' + @varFieldName + '] =         
               REPLACE(CONVERT(varchar, CAST([' + @varFieldName + '] as datetime),10), ''-'', ''/'')       
      WHERE mapJobsID = ' + CAST(@intJobsID as varchar) + '      
             AND ([' + @varFieldName + '] IS NOT NULL OR LTRIM(RTRIM(LEN([' + @varFieldName + '])))>0)      
      AND ISDATE([' + @varFieldName + ']) = 1'        
  WHEN 997 THEN -- mmddyy      
          'UPDATE [' + @varTableName + ']      
     SET [' + @varFieldName + '] =         
               REPLACE(CONVERT(varchar, CAST([' + @varFieldName + '] as datetime),10), ''-'', '''')       
      WHERE mapJobsID = ' + CAST(@intJobsID as varchar) + '      
             AND ([' + @varFieldName + '] IS NOT NULL OR LTRIM(RTRIM(LEN([' + @varFieldName + '])))>0)      
      AND ISDATE([' + @varFieldName + ']) = 1'        
  WHEN  998 THEN -- mmddyyhhnnss      
     'UPDATE [' + @varTableName + ']' +      
     ' SET [' + @varFieldName + '] =       
      REPLACE(CONVERT(VARCHAR, [' + @varFieldName + '], 1), ''/'', '''')      
      + REPLACE(SUBSTRING(CONVERT(VARCHAR, GETDATE(), 113),13,8), '':'', '''')' +      
     ' WHERE mapJobsID = ' + CAST(@intJobsID as varchar) +      
      ' AND ([' + @varFieldName + '] IS NOT NULL OR LTRIM(RTRIM(LEN([' + @varFieldName + '])))>0)' +      
      ' AND ISDATE([' + @varFieldName + ']) = 1'      
  WHEN 999 THEN -- mmddccyy      
     'UPDATE [' + @varTableName + ']' +      
     ' SET [' + @varFieldName + '] =       
      SUBSTRING(CONVERT(varchar, CAST([' + @varFieldName + '] as datetime),101), 1, 2) +       
      SUBSTRING(CONVERT(varchar, CAST([' + @varFieldName + '] as datetime),101), 4, 2) +       
      SUBSTRING(CONVERT(varchar, CAST([' + @varFieldName + '] as datetime),101), 7, 4)' +      
     ' WHERE mapJobsID = ' + CAST(@intJobsID as varchar) +      
      ' AND ([' + @varFieldName + '] IS NOT NULL OR LTRIM(RTRIM(LEN([' + @varFieldName + '])))>0)' +      
      ' AND ISDATE([' + @varFieldName + ']) = 1'      
  WHEN 1000 THEN -- mm/dd/ccyy hh:mm:ss (24h)      
        'UPDATE [' + @varTableName + ']      
        SET  [' + @varFieldName + '] =       
          CONVERT(varchar, CAST([' + @varFieldName + '] as datetime),101) + '' '' +       
          CONVERT(varchar, CAST([' + @varFieldName + '] as datetime),108)      
        WHERE mapJobsID = ' + CAST(@intJobsID as varchar) + '      
        AND [' + @varFieldName + '] IS NOT NULL      
        AND ISDATE([' + @varFieldName + ']) = 1'      
 WHEN 1001 THEN -- ccyymmdd_hh.mm.ss     
        'UPDATE [' + @varTableName + ']      
        SET  [' + @varFieldName + '] =       
          CONVERT(VARCHAR, CAST([' + @varFieldName + '] as datetime),112) + '' '' +       
            + REPLACE(CONVERT(VARCHAR, GETDATE(), 108), '':'', ''.'')    
        WHERE mapJobsID = ' + CAST(@intJobsID as varchar) + ' AND [' + @varFieldName + '] IS NOT NULL  '    
 WHEN 1002 THEN -- ccyymmdd_hhmmss     
        'UPDATE [' + @varTableName + ']      
        SET  [' + @varFieldName + '] =       
          CONVERT(VARCHAR, CAST([' + @varFieldName + '] as datetime),112) + ''_'' +       
            + REPLACE(CONVERT(VARCHAR, GETDATE(), 108), '':'', '''')    
        WHERE mapJobsID = ' + CAST(@intJobsID as varchar) + ' AND [' + @varFieldName + '] IS NOT NULL  '    
 WHEN 1003 THEN -- mmddccyy_mmss     
        'UPDATE [' + @varTableName + ']      
        SET  [' + @varFieldName + '] =       
          replace(CONVERT(VARCHAR, CAST([' + @varFieldName + '] as datetime),110),''-'','''') + ''_'' +       
            + right(REPLACE(CONVERT(VARCHAR, GETDATE(), 108), '':'', ''''),4)    
        WHERE mapJobsID = ' + CAST(@intJobsID as varchar) + ' AND [' + @varFieldName + '] IS NOT NULL  '    
 WHEN 1004 THEN -- ccyymmddhhmmss     
        'UPDATE [' + @varTableName + ']      
        SET  [' + @varFieldName + '] =       
          CONVERT(VARCHAR, CAST([' + @varFieldName + '] as datetime),112) +       
            + REPLACE(CONVERT(VARCHAR, GETDATE(), 108), '':'', '''')    
        WHERE mapJobsID = ' + CAST(@intJobsID as varchar) + ' AND [' + @varFieldName + '] IS NOT NULL  '    
 WHEN 1005 THEN -- ccyymm     
        'UPDATE [' + @varTableName + ']      
        SET  [' + @varFieldName + '] =       
          substring(CONVERT(VARCHAR, CAST([' + @varFieldName + '] as datetime),112),1,6)    
        WHERE mapJobsID = ' + CAST(@intJobsID as varchar) + ' AND [' + @varFieldName + '] IS NOT NULL  '    
    
  ELSE       
     'UPDATE [' + @varTableName + ']' +      
     ' SET [' + @varFieldName + '] =       
      CONVERT(varchar, CAST([' + @varFieldName + '] as datetime),' + CAST(@intCONVERTCode as varchar) + ')' +      
     ' WHERE mapJobsID = ' + CAST(@intJobsID as varchar) +      
      ' AND [' + @varFieldName + '] IS NOT NULL' +      
      ' AND ISDATE([' + @varFieldName + ']) = 1'      
  END      
      
IF (@intPrintSQLOnly = 1)      
 BEGIN      
  PRINT (@varSQL)      
 END      
ELSE      
 BEGIN      
  EXEC (@varSQL)      
 END      
 
 go

 dba.stagetodbo

 go
