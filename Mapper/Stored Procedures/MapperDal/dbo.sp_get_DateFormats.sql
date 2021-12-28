CREATE PROCEDURE stage.sp_get_DateFormats

AS  
  
/******************************************************************  
Purpose	:	This Proc will return date formats and codes used with
			the StaticFileName Job Registry key
Inputs  :
Returns :
Authors :	Jeremy Gannaway		06/06/2013
History	:	Larry Huse 11/11/16 - QC 206639 - Added 1002 & 1003
			Larry Huse 9/12/17 - QC 207635 - Added 1004
Notes	:
*******************************************************************/  

SELECT * FROM
(
--	SELECT 101 as MapperCode,'mm/dd/ccyy' as Format union
	SELECT 112 as MapperCode,'ccyymmdd' as Format union
	SELECT 993,'mmdd' union
	SELECT 994,'ccyy-mm-dd' union
	SELECT 995,'ccyymmddhhmm' union
--	SELECT 996,'mm/dd/yy' union
	SELECT 997,'mmddyy' union
	SELECT 998,'mmddyyhhnnss' union
	SELECT 999,'mmddccyy' union
--	SELECT 1000,'mm/dd/ccyy hh:mm:ss (24h)' union
	SELECT 1001,'ccyymmdd_hh.mm.ss' union
	SELECT 1002,'ccyymmdd_hhmmss' union
	SELECT 1003,'mmddccyy_mmss' union
	select 1004,'ccyymmddhhmmss' union
	select 1005,'ccyymm'

) DateFormats
ORDER BY Format

GO

EXEC	dba.StageToDBO

GO