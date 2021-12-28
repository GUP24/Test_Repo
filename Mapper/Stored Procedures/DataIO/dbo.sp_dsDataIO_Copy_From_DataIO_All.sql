
CREATE PROCEDURE stage.sp_dsDataIO_Copy_From_DataIO_All
			(
				@intClientID			int,
				@intJobID 			int,
				@intDataSetID			int
			)


AS


/******************************************************************
Purpose :	This Procedure will handle copying test data sets from the dsDataIO tables into the 
		DataIO tables for all job types

Inputs  :   	intClientID  		mapEmployersID
		intJobID		mapJobsID
		intDataSetID		mapDataSetID which is used to identify the test data set to be copied
	    	mapClientID
		
Returns :   	None

Authors	:	Richard W Collins	02/12/2014
		New SP documented in QC #189419

History:	Jeremy Gannaway		03/04/2014
			-Added a call to sp_dsVolDm_Copy_From_VolDm_VB
			
		Richard W Collins	03/18/2014
			-Added a call to sp_dsDataIO_Copy_From_DataIO_BAS			
			
		Richard W Collins	03/19/2014
			-Added a call to sp_dsDataIO_Copy_From_DataIO_bSwift

Notes:

DECLARE	@intClientID		int
DECLARE	@intJobID		int
DECLARE	@intDataSetID		int

SET 	@intClientID		= 22043
SET	@intJobID 		= 3330
SET	@intDataSetID 		= 1

EXEC sp_dsDataIO_Copy_From_DataIO_All @intClientID, @intJobID, @intDataSetID


*******************************************************************/

DECLARE	@intError			int
DECLARE	@varMessage			varchar(2000)
DECLARE	@varSPName			varchar(100)
DECLARE @varLogMsg			varchar(255)

DECLARE	@intJobRunLogID		int
DECLARE	@vcRegValue			varchar(255)

/*
	DECLARE	@intClientID		int
	DECLARE	@intJobID		int
	DECLARE	@intDataSetID		int

	SET 	@intClientID		= 22043
	SET	@intJobID 		= 3330
	SET	@intDataSetID 		= 1
*/


SET	@varSPName = 'sp_dsDataIO_Copy_From_DataIO_All'

/***************************************************************

	Retrieve Current Job Run ID

***************************************************************/
SET 	@varLogMsg = 'Get Current Job Rnn Log ID'

EXEC	sp_mapGetDBRegValue @intClientID, @intJobID, 'CurrentJobRunLogID', @vcRegValue OUTPUT
							
SET	@intJobRunLogID	= @vcRegValue

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg


/***************************************************************

	Execute Copy from dsDataIO to DataIO Tables
	
	FML Tables

***************************************************************/

EXEC	sp_dsDataIO_Copy_From_DataIO_FML @intClientID, @intJobID, @intJobRunLogID, @intDataSetID




/***************************************************************

	Execute Copy from dsDataIO to DataIO Tables
	
	TCS Tables

***************************************************************/

EXEC	sp_dsDataIO_Copy_From_DataIO_TCS @intClientID, @intJobID, @intJobRunLogID, @intDataSetID




/***************************************************************

	Execute Copy from dsVolDm to VolDm Tables
	
	VB Source Tables

***************************************************************/

EXEC	sp_dsVolDm_Copy_From_VolDm_VB	@intClientID, @intJobID, @intJobRunLogID, @intDataSetID


/***************************************************************

	Execute Copy from dsDataIO to DataIO Tables
	
	BAS Source Tables + bSwift/BAS Shared DataIOMember table

***************************************************************/

EXEC	sp_dsDataIO_Copy_From_DataIO_BAS @intClientID, @intJobID, @intJobRunLogID, @intDataSetID


/***************************************************************

	Execute Copy from dsDataIO to DataIO Tables
	
	bSwift Source Tables minus DataIOMember table (performed above)

***************************************************************/

EXEC	sp_dsDataIO_Copy_From_DataIO_bSwift @intClientID, @intJobID, @intJobRunLogID, @intDataSetID


RETURN


ERRORHANDLER:
	--Get the SP Name from the SysObjects Table
	SELECT	@varSPName = Name
	FROM	SysObjects
	WHERE	ID = @@PROCID

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error copying dsDataIOFML to DataIOFML tables'
		END
		
	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

GO


EXEC	dba.StageToDBO

GO