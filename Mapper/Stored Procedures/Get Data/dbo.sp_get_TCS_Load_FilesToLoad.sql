CREATE PROCEDURE stage.sp_get_TCS_Load_FilesToLoad

AS

/******************************************************************
Purpose :	This Proc will get "clean" files to be loaded by the TCS
			Load
Inputs  :   			

Returns :   None

Authors :	Jeremy Gannaway		10/11/2012

History	:
07/03/2017     Scott Powell    QC207292 - Exclude Test Customer Number from files to pull 
10/24/2017     Scott Powell    QC207575 - Add reference to Job Data Config table for Bypass Customer numbers 

Notes	:

EXEC sp_get_TCS_Load_FilesToLoad

*******************************************************************/

DECLARE @intError			int
DECLARE @varMessage			varchar(2000)
DECLARE @varSPName			varchar(100)
DECLARE @varLogMsg			varchar(255)

BEGIN TRY
/******************************************************************
  Get Files To Load
*******************************************************************/
SET @varLogMsg = 'Get Files To Load'

SELECT mapAuditLogID, 
	TCSCustomerNumber, 
	CONVERT(datetime, LEFT(ExtractDate, 10)) + CONVERT(datetime, REPLACE(SUBSTRING(ExtractDate,12,12),'.',':')),
	LoadFileName,
	ISNULL(ISNULL(CC.CustomerName, AL.TCSCustomerName), ''),
	ISNULL(CONVERT(varchar, CC.TCSEffectiveDate, 101), '')
FROM mapTCSAuditLog AL
	INNER JOIN (SELECT TCSCustomerNumber as CustNum, MAX(mapAuditLogID) as mxID
				FROM mapTCSAuditLog
				WHERE PreEditComplete = 1
					AND PreEditResult = 1
--				and TCSCustomerNumber <> '999999994'
				GROUP BY TCSCustomerNumber) AL2
		ON AL.mapAuditLogID	= AL2.mxID
	LEFT JOIN mapTCSCustomerConfig CC
		ON AL.TCSCustomerNumber = CC.CustomerNumber
WHERE PreEditComplete = 1
	AND PreEditResult = 1
	AND LoadComplete = 0
	AND TCSCustomerNumber not in 
	(SELECT JDC.Field1               /*  Customer Number  */
		FROM mapJobDataConfig JDC
		where JDC.mapjobid = 2360
		and JDC.mapJobDataConfigDetailID = 153
		and JDC.mapClientID = 60000
		and JDC.ActiveConfiguration = 1)
--	<> '999999994'
ORDER BY mapAuditLogID

END TRY
BEGIN CATCH

   --Get the SP Name
   SELECT @varSPName = OBJECT_NAME(@@PROCID)

   -- Store the Error Message in the var
   SELECT @varMessage = 'Step:' + @varLogMsg + ';Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)

   --This will Raise the Error with the SP Name :: Error Message Set Above
   SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

   RAISERROR(@varMessage, 16, 1)

END CATCH;

go
dba.stagetodbo
go
