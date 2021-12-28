--EXEC DBA.StageToDBO  
  
CREATE PROCEDURE [STAGE].[sp_br_StateToAbbreviation]            
(   
 @intJobsID as int,  
 @intEmployersID as int,  
 @varTableName as varchar(255),  
 @varFieldName as varchar(255),  
 @intPrintSQLOnly as int = 0  
)   
  
  
/******************************************************************  
Purpose : This Proc will convert a full state to an abbreviation  
  
Inputs  :   
  
Returns :   None  
  
Authors : Jeremy Gannaway  08/17/2010  QC#95601  
  
History :     
*******************************************************************/  
  
AS  
  
DECLARE @iErrNo     int       
DECLARE @varSelect     varchar(8000)                    
DECLARE @vcMsg      varchar(1000)                   
  
SET @varSelect =   
'  
UPDATE tbl  
SET ' + @varFieldName + ' = CASE  
 WHEN UPPER(LTRIM(RTRIM(tbl.' + @varFieldName + '))) = ''ALABAMA'' THEN ''AL''  
 WHEN UPPER(LTRIM(RTRIM(tbl.' + @varFieldName + '))) = ''ALASKA'' THEN ''AK''  
 WHEN UPPER(LTRIM(RTRIM(tbl.' + @varFieldName + '))) = ''AMERICAN SAMOA'' THEN ''AS''  
 WHEN UPPER(LTRIM(RTRIM(tbl.' + @varFieldName + '))) = ''ARIZONA '' THEN ''AZ''  
 WHEN UPPER(LTRIM(RTRIM(tbl.' + @varFieldName + '))) = ''ARKANSAS'' THEN ''AR''  
 WHEN UPPER(LTRIM(RTRIM(tbl.' + @varFieldName + '))) = ''CALIFORNIA '' THEN ''CA''  
 WHEN UPPER(LTRIM(RTRIM(tbl.' + @varFieldName + '))) = ''COLORADO '' THEN ''CO''  
 WHEN UPPER(LTRIM(RTRIM(tbl.' + @varFieldName + '))) = ''CONNECTICUT'' THEN ''CT''  
 WHEN UPPER(LTRIM(RTRIM(tbl.' + @varFieldName + '))) = ''DELAWARE'' THEN ''DE''  
 WHEN UPPER(LTRIM(RTRIM(tbl.' + @varFieldName + '))) = ''DISTRICT OF COLUMBIA'' THEN ''DC''  
 WHEN UPPER(LTRIM(RTRIM(tbl.' + @varFieldName + '))) = ''FEDERATED STATES OF MICRONESIA'' THEN ''FM''  
 WHEN UPPER(LTRIM(RTRIM(tbl.' + @varFieldName + '))) = ''FLORIDA'' THEN ''FL''  
 WHEN UPPER(LTRIM(RTRIM(tbl.' + @varFieldName + '))) = ''GEORGIA'' THEN ''GA''  
 WHEN UPPER(LTRIM(RTRIM(tbl.' + @varFieldName + '))) = ''GUAM '' THEN ''GU''  
 WHEN UPPER(LTRIM(RTRIM(tbl.' + @varFieldName + '))) = ''HAWAII'' THEN ''HI''  
 WHEN UPPER(LTRIM(RTRIM(tbl.' + @varFieldName + '))) = ''IDAHO'' THEN ''ID''  
 WHEN UPPER(LTRIM(RTRIM(tbl.' + @varFieldName + '))) = ''ILLINOIS'' THEN ''IL''  
 WHEN UPPER(LTRIM(RTRIM(tbl.' + @varFieldName + '))) = ''INDIANA'' THEN ''IN''  
 WHEN UPPER(LTRIM(RTRIM(tbl.' + @varFieldName + '))) = ''IOWA'' THEN ''IA''  
 WHEN UPPER(LTRIM(RTRIM(tbl.' + @varFieldName + '))) = ''KANSAS'' THEN ''KS''  
 WHEN UPPER(LTRIM(RTRIM(tbl.' + @varFieldName + '))) = ''KENTUCKY'' THEN ''KY''  
 WHEN UPPER(LTRIM(RTRIM(tbl.' + @varFieldName + '))) = ''LOUISIANA'' THEN ''LA''  
 WHEN UPPER(LTRIM(RTRIM(tbl.' + @varFieldName + '))) = ''MAINE'' THEN ''ME''  
 WHEN UPPER(LTRIM(RTRIM(tbl.' + @varFieldName + '))) = ''MARSHALL ISLANDS'' THEN ''MH''  
 WHEN UPPER(LTRIM(RTRIM(tbl.' + @varFieldName + '))) = ''MARYLAND'' THEN ''MD''  
 WHEN UPPER(LTRIM(RTRIM(tbl.' + @varFieldName + '))) = ''MASSACHUSETTS'' THEN ''MA''  
 WHEN UPPER(LTRIM(RTRIM(tbl.' + @varFieldName + '))) = ''MICHIGAN'' THEN ''MI''  
 WHEN UPPER(LTRIM(RTRIM(tbl.' + @varFieldName + '))) = ''MINNESOTA'' THEN ''MN''  
 WHEN UPPER(LTRIM(RTRIM(tbl.' + @varFieldName + '))) = ''MISSISSIPPI'' THEN ''MS''  
 WHEN UPPER(LTRIM(RTRIM(tbl.' + @varFieldName + '))) = ''MISSOURI'' THEN ''MO''  
 WHEN UPPER(LTRIM(RTRIM(tbl.' + @varFieldName + '))) = ''MONTANA'' THEN ''MT''  
 WHEN UPPER(LTRIM(RTRIM(tbl.' + @varFieldName + '))) = ''NEBRASKA'' THEN ''NE''  
 WHEN UPPER(LTRIM(RTRIM(tbl.' + @varFieldName + '))) = ''NEVADA'' THEN ''NV''  
 WHEN UPPER(LTRIM(RTRIM(tbl.' + @varFieldName + '))) = ''NEW HAMPSHIRE'' THEN ''NH''  
 WHEN UPPER(LTRIM(RTRIM(tbl.' + @varFieldName + '))) = ''NEW JERSEY'' THEN ''NJ''  
 WHEN UPPER(LTRIM(RTRIM(tbl.' + @varFieldName + '))) = ''NEW MEXICO'' THEN ''NM''  
 WHEN UPPER(LTRIM(RTRIM(tbl.' + @varFieldName + '))) = ''NEW YORK'' THEN ''NY''  
 WHEN UPPER(LTRIM(RTRIM(tbl.' + @varFieldName + '))) = ''NORTH CAROLINA'' THEN ''NC''  
 WHEN UPPER(LTRIM(RTRIM(tbl.' + @varFieldName + '))) = ''NORTH DAKOTA'' THEN ''ND''  
 WHEN UPPER(LTRIM(RTRIM(tbl.' + @varFieldName + '))) = ''NORTHERN MARIANA ISLANDS'' THEN ''MP''  
 WHEN UPPER(LTRIM(RTRIM(tbl.' + @varFieldName + '))) = ''OHIO'' THEN ''OH''  
 WHEN UPPER(LTRIM(RTRIM(tbl.' + @varFieldName + '))) = ''OKLAHOMA'' THEN ''OK''  
 WHEN UPPER(LTRIM(RTRIM(tbl.' + @varFieldName + '))) = ''OREGON'' THEN ''OR''  
 WHEN UPPER(LTRIM(RTRIM(tbl.' + @varFieldName + '))) = ''PALAU'' THEN ''PW''  
 WHEN UPPER(LTRIM(RTRIM(tbl.' + @varFieldName + '))) = ''PENNSYLVANIA'' THEN ''PA''  
 WHEN UPPER(LTRIM(RTRIM(tbl.' + @varFieldName + '))) = ''PUERTO RICO'' THEN ''PR''  
 WHEN UPPER(LTRIM(RTRIM(tbl.' + @varFieldName + '))) = ''RHODE ISLAND'' THEN ''RI''  
 WHEN UPPER(LTRIM(RTRIM(tbl.' + @varFieldName + '))) = ''SOUTH CAROLINA'' THEN ''SC''  
 WHEN UPPER(LTRIM(RTRIM(tbl.' + @varFieldName + '))) = ''SOUTH DAKOTA'' THEN ''SD''  
 WHEN UPPER(LTRIM(RTRIM(tbl.' + @varFieldName + '))) = ''TENNESSEE'' THEN ''TN''  
 WHEN UPPER(LTRIM(RTRIM(tbl.' + @varFieldName + '))) = ''TEXAS'' THEN ''TX''  
 WHEN UPPER(LTRIM(RTRIM(tbl.' + @varFieldName + '))) = ''UTAH'' THEN ''UT''  
 WHEN UPPER(LTRIM(RTRIM(tbl.' + @varFieldName + '))) = ''VERMONT'' THEN ''VT''  
 WHEN UPPER(LTRIM(RTRIM(tbl.' + @varFieldName + '))) = ''VIRGIN ISLANDS'' THEN ''VI''  
 WHEN UPPER(LTRIM(RTRIM(tbl.' + @varFieldName + '))) = ''VIRGINIA '' THEN ''VA''  
 WHEN UPPER(LTRIM(RTRIM(tbl.' + @varFieldName + '))) = ''WASHINGTON'' THEN ''WA''  
 WHEN UPPER(LTRIM(RTRIM(tbl.' + @varFieldName + '))) = ''WEST VIRGINIA'' THEN ''WV''  
 WHEN UPPER(LTRIM(RTRIM(tbl.' + @varFieldName + '))) = ''WISCONSIN'' THEN ''WI''  
 WHEN UPPER(LTRIM(RTRIM(tbl.' + @varFieldName + '))) = ''WYOMING'' THEN ''WY''  
ELSE tbl.' + @varFieldName + '  
END  
FROM ' + @varTableName + ' tbl  
WHERE tbl.mapJobsID = ' + CONVERT(varchar, @intJobsID) + '  
 AND tbl.mapEmployersID = ' + CONVERT(varchar, @intEmployersID) + ''  
  
IF(@intPrintSQLOnly = 1)                    
 PRINT @varSelect                    
ELSE                    
 EXEC(@varSelect)     
  
RETURN                    
                    
ERRORHANDLER:                    
 SELECT @vcMsg =                     
  CASE @iErrNo                    
   WHEN 1 THEN 'sp_br_StateToAbbreviation:: Cannot update using SQL statement ' + char(13) + @varSelect      
  END                    
                    
 RAISERROR(@vcMsg, 16, 1)                    
                    
 RETURN 