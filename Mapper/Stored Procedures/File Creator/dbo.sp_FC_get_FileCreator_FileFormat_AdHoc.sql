CREATE PROCEDURE stage.sp_FC_get_FileCreator_FileFormat_AdHoc  
(  
 @intJobsID  as int  
)  
  
AS  
  
/******************************************************************  
Purpose : This Proc will get unique filenames that need to be archived  
  
Inputs : JobID  
  
Returns : None  
  
Authors : Christopher Richards 06/13/2002  
  
History : Richard W Collins  05/17/2005  
   Per TD #3948, added code to filter out FileCreator steps  
   which are not Active.  
  
   Sean Dwyer    11/16/2012  
   Added additional field ExcelSheetName(QC# 164098)  
     
   Jeremy Gannaway   11/18/2012  
   Added additional field ConnectionString QC# 167655)  
Notes :  
  
*******************************************************************/  
  
DECLARE @intError  int  
DECLARE @varMessage  varchar(255)  
DECLARE @varSPName  varchar(50)  
  
SET NOCOUNT ON  
  
--Get the Normal Records  
SELECT DISTINCT  
  MFC.FileDirectory,  
  ISNULL(MFC.FileNamePrefix,'') + ISNULL(MFC.FileName,'') + ISNULL(MFC.FileNameSuffix,'') as FileName,  
  MFC.ParentFileFormatsID,  
  -1 as mapFileFormatsID,  
  MFC.mapFileCreatorID,  
  'TableName' as TableName,  
  MFC.UseSQL,  
  MFC.SQLStatement,  
  MFC.ProcessOrder,  
  -1 AS UseStandard,  
  MFC.mapFileTypesID,  
  MFC.mapDelimTypesID,  
  MFC.PrintHeader,  
  D.DelimChars,  
  D.ASCIIDelimChars,  
  MFC.ExcelSheetName,  
  ISNULL(  (SELECT 'Server=' + ServerName + ';Database=' + DatabaseName + ';Trusted_Connection=yes;'  
   FROM mapServerAddresses  
   WHERE mapServerAddressesID = MFC.SourceServerID), '') as ConnectionString  
FROM  mapFileCreator MFC  
  LEFT JOIN mapDelimTypes D ON MFC.mapDelimTypesID = D.mapDelimTypesID  
WHERE MFC.mapJobsID = @intJobsID  
AND  MFC.mapFileCreatorStandardID IS NULL  
AND  mapFileFormatsID IS NULL  
AND  ISNULL(MFC.[ActiveFileCreatorStep],0) = 1  
ORDER BY ProcessOrder  
  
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
   WHEN 1 THEN 'Error There was a Problem getting the mapFileCreator Values'  
   END  
  
 --This will Raise the Error with the SP Name :: Error Message Set Above  
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')  
 RAISERROR(@varMessage, 16, 1)  
  
 RETURN  

go
dba.stagetodbo
go
