create PROCEDURE stage.sp_Sync_InsertUpdate_mapJobPAYDEDConfig
(
	@mapJobID int,
	@PolicyID varchar(6),
	@Division varchar(9),
	@PayrollBillIndicator char(1),
	@RecycledPremiumIndicator char(1),
	@SSNEEID char(1),
	@PremiumFactor varchar(5),
	@DataControlNumber varchar(3),
	@AllChangeIndicator char(1),
	@AccumulationTypeIndicator char(1),
	@DrawFrequency varchar(10),
	@BillDay int,
	@CustomerIdentifier varchar(50)
)

AS

/******************************************************************
Purpose	:	This proc will insert the parameters into the mapJobPAYDEDConfig Table

Inputs	:	mapJobPAYDEDConfig fields

Returns	:	None

Authors	:	Larry Huse 6/28/16

History	:	

Notes	:

*******************************************************************/

DECLARE @intError  int
DECLARE @varMessage  varchar(255)
DECLARE @varSPName  varchar(50)

INSERT INTO [dbo].[mapJobPAYDEDConfig]
           ([mapJobID]
           ,[PolicyID]
           ,[Division]
           ,[PayrollBillIndicator]
           ,[RecycledPremiumIndicator]
           ,[SSNEEID]
           ,[PremiumFactor]
           ,[DataControlNumber]
           ,[AllChangeIndicator]
           ,[AccumulationTypeIndicator]
           ,[DrawFrequency]
           ,[BillDay]
           ,[CustomerIdentifier])
     VALUES
           (@mapJobID,
		   @PolicyID,
		   @Division,
		   @PayrollBillIndicator,
		   @RecycledPremiumIndicator,
		   @SSNEEID,
		   @PremiumFactor,
		   @DataControlNumber,
		   @AllChangeIndicator,
		   @AccumulationTypeIndicator,
		   @DrawFrequency,
		   @BillDay,
		   @CustomerIdentifier)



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
   WHEN 1 THEN 'Error There was a Problem Truncating the BAFF Tables'
   WHEN 2 THEN 'Error There was a Problem Deleting the specified Employer in the BAFF Tables'
   END

 --This will Raise the Error with the SP Name :: Error Message Set Above
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
 RAISERROR(@varMessage, 16, 1)

 RETURN

go
dba.stagetodbo
go
