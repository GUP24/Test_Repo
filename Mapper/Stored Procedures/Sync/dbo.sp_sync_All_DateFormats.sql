CREATE PROCEDURE stage.sp_sync_All_DateFormats

AS

/******************************************************************
Purpose :	This Proc will return data for "All-Date Formats" in MCC
Inputs  :   None		
Returns :   None
Authors	:	Felipe De Jesus		05/21/2012
History	:	Larry Huse 3/14/16 - QC 205126 - Added mapper type 1002
			Larry Huse 11/11/16 - QC 206639 - Added mapper type 1003
			Larry Huse 9/12/17 - QC 207635 - Added mapper type 1004
Notes	:		
*******************************************************************/
DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

/*
BEGIN TRAN

ROLLBACK

COMMIT
*/

CREATE TABLE #tmpmapDateCode
(
	codeID int PRIMARY KEY IDENTITY,
	Format varchar(255),
	MapperCode varchar(255),
	SQLCode varchar(255)
);

INSERT INTO #tmpmapDateCode (MapperCode, Format, SQLCode)
VALUES('','mm/dd/yy','1'),
		('','yy.mm.dd','2'),
		('','dd/mm/yy','3'),
		('','dd.mm.yy','4'),
		('','dd-mm-yy','5'),
		('','dd Mmm yy','6'),
		('','Mmm dd, yy','7'),
		('','hh:mm:ss','8'),
		('','Mmm dd ccyy hh:mm:ss:fff AM/PM','9'),
		('','mm-dd-yy','10'),
		('','yy/mm/dd','11'),
		('','yymmdd','12'),
		('','hh:mm:ss:fff','14'),
		('','mmm dd ccyy hh:mm AM/PM','100'),		
		('101','mm/dd/ccyy','101'),
		('','ccyy.mm.dd','102'),
		('','dd/mm/ccyy','103'),
		('','dd.mm.ccyy','104'),
		('','dd-mm-ccyy','105'),
		('','dd Mmm ccyy','106'),
		('','Mmm dd, ccyy','107'),
		('','Mmm dd yy hh:mm:ss:fff AM/PM','109'),
		('','mm-dd-ccyy','110'),
		('','ccyy/mm/dd','111'),
		('112','ccyymmdd','112'),
		('','dd Mmm ccyy hh:mm:ss:fff','113'),
		('','ccyy-mm-dd hh:mm:ss','120'),
		('','ccyy-mm-dd hh:mm:ss:fff','121'),
		('','ccyy-mm-ddThh:mm:ss:fff','126'),
		('','dd Mmm ccyy hh:mm:ss:fff AM/PM','130'),
		('','dd/mm/yy hh:mm:ss:fff AM/PM','131'),
		('993','mmdd',''),
		('994','ccyy-mm-dd',''),
		('995','ccyymmddhhmm',''),
		('996','mm/dd/yy',''),
		('997','mmddyy',''),
		('998','mmddyyhhnnss',''),
		('999','mmddccyy',''),
		('1000','mm/dd/ccyy hh:mm:ss (24h)',''),
		('1001', 'ccyymmdd_hh.mm.ss',''),
		('1002', 'ccyymmdd_hhmmss',''),
		('1003', 'mmddccyy_mmss',''),
		('1004', 'ccyymmddhhmmss',''),
		('1005', 'ccyymm','');
		
SELECT Format, MapperCode, SQLCode
FROM #tmpmapDateCode
ORDER BY Format

DROP TABLE #tmpmapDateCode


IF @@ERROR != 0 
	BEGIN
		GOTO ERRORHANDLER
	END

RETURN

ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 'Error There was a problem retrieving the data'			

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
